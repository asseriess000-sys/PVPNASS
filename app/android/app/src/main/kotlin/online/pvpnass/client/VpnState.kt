package online.pvpnass.client

import android.content.*
import android.os.*
import android.net.VpnService
import android.provider.Settings
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import android.app.PendingIntent
import bridge.Bridge
import io.flutter.plugin.common.EventChannel
import org.json.JSONObject
import java.io.File
import java.security.KeyStore
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledThreadPoolExecutor
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

internal object VpnState {
    val main = Handler(Looper.getMainLooper())
    // Удаляем отменённые отсчёты сразу, не удерживая через них старую службу.
    val worker = ScheduledThreadPoolExecutor(1).apply { removeOnCancelPolicy = true }
    val probes = Executors.newFixedThreadPool(2)
    val windows = AndroidWindows<EventChannel.EventSink>()
    val visible get() = windows.visible
    @Volatile var refreshStats: (() -> Unit)? = null
    @Volatile var switchVpn: ((SwitchRequest) -> String?)? = null
    @Volatile var proxyAccess: Map<String, Any>? = null
    // Состояние Android может измениться вне приложения. Плитка при нажатии
    // сверяется с системой ещё раз. После остановки службы результат неизвестен.
    @Volatile var protectionStatus: (() -> Map<String, Boolean>?)? = null
    @Volatile var appPolicy: (() -> TunnelSettings?)? = null
    @Volatile var background: (() -> Map<String, Boolean?>)? = null
    var reviewNotifications: ((String?) -> Unit)? = null
    @Volatile var alwaysOn: Boolean? = null
    @Volatile var pending: JSONObject? = null
    var tile: VpnTile? = null
    @Volatile var widgetStop: PendingIntent? = null
    @Volatile var tileServer: String? = null
    @Volatile var tileStatus: String? = null
    @Volatile var settingsLabel: String? = null
    val stops = StopGeneration()
    val cleanup = SessionCleanup()
    val plans = SessionSwitchPlans<JSONObject, android.net.Network>()
    @Volatile private var sequence = 0L
    private var session = 0L
    // В отличие от кэша быстрого запуска этот набор существует и при
    // отключённом сохранении профиля. В снимок UI и журнал он не попадает.
    private var protectedNodes = emptySet<Long>()
    @Synchronized
    fun canReplaceNodes(changed: Set<Long>): Boolean {
        val route = ReleaseHttp.route()
        return SubscriptionPlan.canReplace(changed, protectedNodes + plans.protectedNodes,
            connected = route == InstallPolicy.Route.XRAY,
            idle = route == InstallPolicy.Route.PLATFORM,
            busy = pending != null || cleanup.failed || snapshot["stopEpoch"] != stops.current)
    }
    @Volatile var snapshot: Map<String, Any?> =
        mapOf("phase" to "disconnected", "stopEpoch" to 0L, "eventSeq" to 0L, "sessionSeq" to 0L)
        private set
    val active get() = isActivePhase(snapshot["phase"])
    val proxyOnly get() = snapshot.let { it["proxyOnly"] == true && isActivePhase(it["phase"]) }
    @Volatile private var traffic = SessionTraffic()

    // Читаем политику только для открытого пользователем окна. Если VPN
    // успел смениться или началась остановка, скрываем старый результат.
    fun readAppPolicy(arguments: Any?, reply: (Map<String, Any?>?) -> Unit) {
        val draft = arguments as? Map<*, *> ?: return reply(null)
        val node = (draft["node"] as? Number)?.toLong() ?: return reply(null)
        val reader = appPolicy ?: return reply(null)
        fun current() = appSession(snapshot, node, stops.current,
            pending != null || cleanup.failed || appPolicy !== reader)
        val session = current() ?: return reply(null)
        worker.execute {
            val report = runCatching {
                if (current() != session) return@runCatching null
                val policy = reader() ?: return@runCatching null
                val flags = runCatching { protectionStatus?.invoke() }.getOrNull()
                policy.appReport(draft, flags)
            }.getOrNull()
            main.post { reply(report.takeIf { current() == session }) }
        }
    }

    fun stop(managed: Boolean) {
        // Либо публикация connected завершилась до остановки, либо служба
        // увидит новый номер и не выдаст запоздалое подтверждение.
        synchronized(this) {
            stops.stop(managed)
            plans.clear()
        }
        if (!managed) ReleaseInstaller.manualStop()
    }

    // Снимок и сообщения очереди могут прийти в Flutter в обратном порядке.
    // Отказ в устаревшей команде тоже передаёт свежий номер ручной остановки.
    @Synchronized
    fun currentSnapshot(): Map<String, Any?> {
        val epoch = stops.current
        if (snapshot["stopEpoch"] != epoch) {
            snapshot = snapshot + mapOf("stopEpoch" to epoch, "eventSeq" to ++sequence,
                "phase" to if (active) "disconnecting" else snapshot["phase"])
            ReleaseHttp.sessionChanged()
        }
        return snapshot
    }

    fun finishCounters() {
        val up = runCatching { Bridge.queryStats(true) }.getOrNull()
        val down = runCatching { Bridge.queryStats(false) }.getOrNull()
        synchronized(this) { traffic.finishCore(up, down) }
    }

    @Synchronized
    fun emit(phase: String, request: JSONObject? = null, error: String? = null,
             seconds: Long = 0, up: Long = 0, down: Long = 0,
             sentBytes: Long? = null, receivedBytes: Long? = null,
             status: String? = null, expectedEpoch: Long? = null) {
        if (!stops.accepts(expectedEpoch)) return
        if (cleanup.failed && error != "cleanupFailed") {
            if (snapshot["error"] != "cleanupFailed") {
                AndroidBackground.events.record(BackgroundEvent.CLEANUP_FAILED)
            }
            return emit("error", request, "cleanupFailed")
        }
        if (phase == "connecting" && !active) traffic = SessionTraffic()
        traffic.record(sentBytes, receivedBytes)
        val seq = ++sequence
        if (phase == "connected" && (snapshot["phase"] != phase ||
                snapshot["node"] != request?.optLong("node"))) session = seq
        val value = mapOf("phase" to phase, "stopEpoch" to stops.current,
            "eventSeq" to seq, "sessionSeq" to session,
            "alwaysOn" to alwaysOn?.takeIf { isActivePhase(phase) && request?.optString("mode") != "proxy" },
            "proxyOnly" to (request?.optString("mode") == "proxy"),
            "localProxy" to (proxyAccess != null),
            "node" to request?.optLong("node"),
            "profile" to request?.optBoolean("profile"), "error" to error,
            "seconds" to seconds, "up" to up, "down" to down,
            "accumulatedSentBytes" to traffic.sent, "accumulatedReceivedBytes" to traffic.received,
            "sentBytes" to sentBytes, "receivedBytes" to receivedBytes)
        val changed = snapshot["phase"] != phase || snapshot["error"] != error ||
            snapshot["stopEpoch"] != value["stopEpoch"] ||
            snapshot["node"] != value["node"] ||
            snapshot["alwaysOn"] != value["alwaysOn"]
        if (changed) {
            protectedNodes = if (phase == "connected" && request != null) buildSet {
                add(request.optLong("node", -1L))
                val others = request.optJSONArray("selectorIds")
                if (others != null) for (i in 0 until others.length()) add(others.optLong(i, -1L))
            } else emptySet()
            tileServer = request?.optString("name")?.takeIf { phase == "connected" }
            tileStatus = status ?: request?.optString(if (phase == "connected") "on" else "busy")
                ?.takeIf { isActivePhase(phase) }
            settingsLabel = request?.optString("vpnSettings")?.takeIf { it.isNotBlank() && isActivePhase(phase) }
        }
        snapshot = value
        if (changed) ReleaseHttp.sessionChanged()
        if (!changed && !visible) return
        main.post {
            if (changed && isActivePhase(phase)) SubscriptionJob.vpnStarted()
            for (sink in windows.targets(changed)) sink.success(value)
            if (changed) tile?.update()
            if (changed) VpnWidget.changed()
        }
    }

    fun assets(context: Context, starting: Boolean = false) =
        GeoRuntime.assets(context.applicationContext, starting)

    fun launch(context: Context, action: String, managed: Boolean = false, fromTile: Boolean = false) {
        if (cleanup.failed && !(action == "stop" && active)) return
        val service = if (targetProxy(action, pending?.optString("mode"), proxyOnly)) ProxyService::class.java
            else PvpnVpnService::class.java
        val i = Intent(context, service).setAction(action)
            .putExtra("managed", managed)
            .putExtra("fromTile", fromTile)
            .putExtra("stopEpoch", stops.current)
        if (Build.VERSION.SDK_INT >= 26 && action != "stop") context.startForegroundService(i)
        else context.startService(i)
    }
}

// Для запуска без Flutter сохраняется только последний успешно открытый профиль.
// AndroidKeyStore не отдаёт приложению байты ключа.
internal object LastSession {
    fun prefs(c: Context) = c.getSharedPreferences("vpn", Context.MODE_PRIVATE)
    fun reusable(c: Context) = prefs(c).let {
        canRestoreProfile(it.getLong("node", -1), it.getInt("profileRevision", 0))
    }
    private fun key(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getKey("vpn", null) as? SecretKey)?.let { return it }
        return KeyGenerator.getInstance("AES", "AndroidKeyStore").apply {
            init(KeyGenParameterSpec.Builder("vpn", KeyProperties.PURPOSE_ENCRYPT or
                KeyProperties.PURPOSE_DECRYPT).setBlockModes("GCM")
                .setEncryptionPaddings("NoPadding").build())
        }.generateKey()
    }

    private fun file(c: Context) = android.util.AtomicFile(File(c.noBackupFilesDir, "session"))
    fun save(c: Context, r: JSONObject, sticky: Boolean = false) {
        require(r.optString("mode") != "proxy")
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, key())
        val bytes = cipher.iv + cipher.doFinal(r.toString().toByteArray())
        val f = file(c)
        val out = f.startWrite()
        try {
            out.write(bytes)
            f.finishWrite(out)
        } catch (e: Exception) {
            f.failWrite(out)
            throw e
        }
        val selected = r.optJSONArray("selectorIds")
        val ids = (0 until (selected?.length() ?: 0)).map { selected!!.getLong(it).toString() }.toSet()
        val edit = prefs(c).edit().putLong("node", r.getLong("node")).putBoolean("active", true)
            .putLong("activeSince", System.currentTimeMillis())
            .putInt("profileRevision", PROFILE_REVISION)
            .putStringSet("selectorIds", ids)
        if (!sticky) edit.remove("restartSince").remove("restartCount")
        edit.apply()
    }

    // Только из очереди службы. При перезапуске процесса прежний счётчик
    // восстановления в памяти уже потерян. Сохраняем предел до запуска Xray.
    fun canResume(c: Context, sticky: Boolean): Boolean {
        val p = prefs(c)
        if (!mayRestore(p.getBoolean("active", false), reusable(c),
                p.getLong("activeSince", 0), AndroidBackground.userExit(c))) return false
        if (!sticky) return p.getBoolean("boot", false)
        val window = RestartWindow(p.getLong("restartSince", 0),
            p.getInt("restartCount", 0)).take(System.currentTimeMillis()) ?: return false
        return p.edit().putLong("restartSince", window.since)
            .putInt("restartCount", window.count).commit()
    }

    // Проверяем только ранее сохранённый профиль. Добавление варианта
    // в другой подписке не отменяет запуск из плитки и разовый резерв.
    fun invalidateIfStale(c: Context, ids: Set<Long>) {
        val state = prefs(c)
        val primary = state.getLong("node", -1)
        val others = state.getStringSet("selectorIds", emptySet()).orEmpty()
        if (SubscriptionPlan.stale(ids, primary, others)) clear(c)
    }

    fun clear(c: Context) {
        VpnState.plans.clear()
        file(c).delete()
        prefs(c).edit().remove("node").remove("active").remove("selectorIds")
            .remove("profileRevision").remove("activeSince")
            .remove("restartSince").remove("restartCount").apply()
    }

    fun read(c: Context): JSONObject {
        check(reusable(c))
        val data = file(c).readFully()
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, data, 0, 12))
        return JSONObject(String(cipher.doFinal(data, 12, data.size - 12), Charsets.UTF_8))
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val prefs = LastSession.prefs(context)
        if (VpnState.cleanup.failed || intent.action != Intent.ACTION_BOOT_COMPLETED || !prefs.getBoolean("boot", false)
            || !prefs.getBoolean("active", false) || !LastSession.reusable(context)) return
        val pending = goAsync()
        val c = context.applicationContext
        val epoch = VpnState.stops.current
        val since = prefs.getLong("activeSince", 0)
        VpnState.probes.execute {
            val allowed = runCatching { LastSession.canResume(c, sticky = false) }.getOrDefault(false)
            VpnState.main.post {
                try {
                    val unchanged = VpnState.stops.accepts(epoch) && !VpnState.active &&
                        since == prefs.getLong("activeSince", 0)
                    if (unchanged && allowed && VpnAdmission.canStart(c) && VpnService.prepare(c) == null) {
                        VpnState.launch(c, "boot")
                    } else {
                        // Сведения Android о завершении процесса со временем
                        // вытесняются. Не оставляем разрешение на старый сеанс.
                        if (unchanged) prefs.edit().putBoolean("active", false).apply()
                        AndroidBackground.events.record(BackgroundEvent.RESTORE_SKIPPED)
                    }
                } catch (_: RuntimeException) {
                    AndroidBackground.events.record(BackgroundEvent.START_FAILED)
                } finally {
                    pending.finish()
                }
            }
        }
    }
}

class VpnTile : TileService() {
    override fun onStartListening() { VpnState.tile = this; update() }
    override fun onStopListening() { if (VpnState.tile === this) VpnState.tile = null }
    fun update() {
        // Шторку могли закрыть между onStartListening и ответом ядра.
        refreshNotification {
            qsTile?.apply {
                val connected = tileActive(VpnState.snapshot["phase"])
                state = if (connected) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
                val details = LastSession.prefs(this@VpnTile).getBoolean("android.tileDetails", false)
                val server = VpnState.tileServer?.takeIf { details && !isLocked }
                val settings = useVpnSettings(VpnState.alwaysOn, VpnState.proxyOnly, VpnState.active)
                val status = if (settings) VpnState.settingsLabel ?: getString(R.string.vpn_settings)
                    else VpnState.tileStatus?.takeIf { details || !connected }
                label = server?.takeIf { it.isNotBlank() } ?: "PVPNASS"
                if (Build.VERSION.SDK_INT >= 29) subtitle = status
                contentDescription = listOfNotNull("PVPNASS", server, status).joinToString(" · ")
                updateTile()
            }
        }
    }
    override fun onClick() {
        if (isLocked) unlockAndRun { toggle() } else toggle()
    }
    private fun toggle() {
        if (VpnState.cleanup.failed && !VpnState.active) openApp()
        else if (VpnState.active) {
            val status = runCatching { VpnState.protectionStatus?.invoke() }.getOrNull()
            if (useVpnSettings(status?.get("alwaysOn") ?: VpnState.alwaysOn, VpnState.proxyOnly, true)) {
                if (runCatching { open(Intent(Settings.ACTION_VPN_SETTINGS)) }.isFailure) openApp()
            } else VpnState.launch(this, "stop", fromTile = true)
        } else if (LastSession.reusable(this) && VpnAdmission.canStart(this) && VpnService.prepare(this) == null) {
            VpnState.launch(this, "restore")
        } else openApp()
    }

    private fun openApp() = open(Intent(this, MainActivity::class.java).setAction(VpnWidget.HOME))

    @Suppress("DEPRECATION")
    private fun open(intent: Intent) {
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (Build.VERSION.SDK_INT >= 34) startActivityAndCollapse(
            PendingIntent.getActivity(this, 0, intent, PendingIntent.FLAG_IMMUTABLE))
        else startActivityAndCollapse(intent)
    }
}
