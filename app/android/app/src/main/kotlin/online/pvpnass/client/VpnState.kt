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
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

internal object VpnState {
    val main = Handler(Looper.getMainLooper())
    val worker = Executors.newSingleThreadScheduledExecutor()
    val probes = Executors.newFixedThreadPool(2)
    val windows = AndroidWindows<EventChannel.EventSink>()
    val visible get() = windows.visible
    @Volatile var refreshStats: (() -> Unit)? = null
    @Volatile var proxyAccess: Map<String, Any>? = null
    // Состояние Android может измениться вне приложения. Плитка при нажатии
    // сверяется с системой ещё раз. После остановки службы результат неизвестен.
    @Volatile var protectionStatus: (() -> Map<String, Boolean>?)? = null
    @Volatile var alwaysOn: Boolean? = null
    var pending: JSONObject? = null
    var tile: VpnTile? = null
    @Volatile var tileServer: String? = null
    @Volatile var tileStatus: String? = null
    @Volatile var settingsLabel: String? = null
    val stops = StopGeneration()
    @Volatile var snapshot: Map<String, Any?> = mapOf("phase" to "disconnected", "stopEpoch" to 0L)
    val active get() = isActivePhase(snapshot["phase"])
    val proxyOnly get() = snapshot.let { it["proxyOnly"] == true && isActivePhase(it["phase"]) }
    @Volatile private var traffic = SessionTraffic()

    fun finishCounters() {
        val up = runCatching { Bridge.queryStats(true) }.getOrNull()
        val down = runCatching { Bridge.queryStats(false) }.getOrNull()
        synchronized(this) { traffic.finishCore(up, down) }
    }

    @Synchronized
    fun emit(phase: String, request: JSONObject? = null, error: String? = null,
             seconds: Long = 0, up: Long = 0, down: Long = 0,
             sentBytes: Long? = null, receivedBytes: Long? = null) {
        if (phase == "connecting" && !active) traffic = SessionTraffic()
        traffic.record(sentBytes, receivedBytes)
        val value = mapOf("phase" to phase, "stopEpoch" to stops.current,
            "alwaysOn" to alwaysOn?.takeIf { isActivePhase(phase) && request?.optString("mode") != "proxy" },
            "proxyOnly" to (request?.optString("mode") == "proxy"),
            "localProxy" to (proxyAccess != null),
            "node" to request?.optLong("node"),
            "profile" to request?.optBoolean("profile"), "error" to error,
            "seconds" to seconds, "up" to up, "down" to down,
            "accumulatedSentBytes" to traffic.sent, "accumulatedReceivedBytes" to traffic.received,
            "sentBytes" to sentBytes, "receivedBytes" to receivedBytes)
        val changed = snapshot["phase"] != phase || snapshot["stopEpoch"] != value["stopEpoch"] ||
            snapshot["alwaysOn"] != value["alwaysOn"]
        if (changed) {
            tileServer = request?.optString("name")?.takeIf { phase == "connected" }
            tileStatus = request?.optString(if (phase == "connected") "on" else "busy")
                ?.takeIf { isActivePhase(phase) }
            settingsLabel = request?.optString("vpnSettings")?.takeIf { it.isNotBlank() && isActivePhase(phase) }
        }
        snapshot = value
        if (!changed && !visible) return
        main.post {
            if (changed && isActivePhase(phase)) SubscriptionJob.vpnStarted()
            for (sink in windows.targets(changed)) sink.success(value)
            if (changed) tile?.update()
        }
    }

    private var ready = false
    @Synchronized fun assets(context: Context) {
        if (ready) return
        val dir = File(context.noBackupFilesDir, "geo")
        dir.mkdirs()
        // Базы занимают десятки мегабайт. Переписываем их только после
        // обновления APK, сохраняя прежнюю копию при прерванной записи.
        @Suppress("DEPRECATION")
        val revision = context.packageManager.getPackageInfo(context.packageName, 0).lastUpdateTime
        val prefs = LastSession.prefs(context)
        val refresh = prefs.getLong("geo.updated", -1) != revision
        for (name in listOf("geoip.dat", "geosite.dat")) {
            val file = File(dir, name)
            if (!refresh && file.length() > 0) continue
            val dest = android.util.AtomicFile(file)
            context.assets.open(name).use { input ->
                val out = dest.startWrite()
                try {
                    input.copyTo(out)
                    dest.finishWrite(out)
                } catch (e: Exception) {
                    dest.failWrite(out)
                    throw e
                }
            }
        }
        if (refresh) prefs.edit().putLong("geo.updated", revision).apply()
        Bridge.setAssets(dir.path)
        ready = true
    }

    fun launch(context: Context, action: String, managed: Boolean = false, fromTile: Boolean = false) {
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
    fun save(c: Context, r: JSONObject) {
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
        prefs(c).edit().putLong("node", r.getLong("node")).putBoolean("active", true)
            .putInt("profileRevision", PROFILE_REVISION)
            .putStringSet("selectorIds", ids).apply()
    }

    fun clear(c: Context) {
        file(c).delete()
        prefs(c).edit().remove("node").remove("active").remove("selectorIds")
            .remove("profileRevision").apply()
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
        if (intent.action == Intent.ACTION_BOOT_COMPLETED && prefs.getBoolean("boot", false)
            && prefs.getBoolean("active", false) && LastSession.reusable(context)
            && VpnService.prepare(context) == null) {
            runCatching { VpnState.launch(context, "restore") }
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
                state = if (VpnState.active) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
                val details = LastSession.prefs(this@VpnTile).getBoolean("android.tileDetails", false)
                val server = VpnState.tileServer?.takeIf { details && !isLocked }
                val settings = useVpnSettings(VpnState.alwaysOn, VpnState.proxyOnly, VpnState.active)
                val status = if (settings) VpnState.settingsLabel ?: getString(R.string.vpn_settings)
                    else VpnState.tileStatus?.takeIf { details }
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
        if (VpnState.active) {
            val status = runCatching { VpnState.protectionStatus?.invoke() }.getOrNull()
            if (useVpnSettings(status?.get("alwaysOn") ?: VpnState.alwaysOn, VpnState.proxyOnly, true)) {
                if (runCatching { open(Intent(Settings.ACTION_VPN_SETTINGS)) }.isFailure) openApp()
            } else VpnState.launch(this, "stop", fromTile = true)
        } else if (LastSession.reusable(this) && VpnService.prepare(this) == null) {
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
