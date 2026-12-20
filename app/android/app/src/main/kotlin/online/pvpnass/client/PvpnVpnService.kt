package online.pvpnass.client

import android.app.*
import android.content.*
import android.net.*
import android.os.*
import bridge.Bridge
import org.json.JSONObject
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit

class PvpnVpnService : VpnService() {
    // Все операции с ядром идут последовательно, даже если окно уже закрыто.
    private val worker = VpnState.worker
    private var tun: ParcelFileDescriptor? = null
    private var request: JSONObject? = null
    private var tick: ScheduledFuture<*>? = null
    private var retry: ScheduledFuture<*>? = null
    private var startTime = 0L
    private var lastTime = 0L
    private var lastUp = 0L
    private var lastDown = 0L
    private var watching = false
    private var attempts = 0
    private var lastNotification: List<Any?>? = null
    private val power by lazy { getSystemService(PowerManager::class.java) }
    private val cm by lazy { getSystemService(ConnectivityManager::class.java) }
    private val notifications by lazy { getSystemService(NotificationManager::class.java) }
    private val networks = NetworkHandover<Network>(
        later = { action -> worker.schedule({ action() }, 1800, TimeUnit.MILLISECONDS) },
        bind = { n -> runCatching { setUnderlyingNetworks(n?.let { arrayOf(it) }) } },
        waiting = { VpnState.emit("connecting", request, seconds = elapsed()); show() },
        resume = { if (retry?.isDone != false) reportAfterReturn() },
        restart = { scheduleRestart(0) },
    )
    private fun cellular(caps: NetworkCapabilities?) = isCellularPath(
        caps?.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) == true,
        caps?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true,
        caps?.hasTransport(NetworkCapabilities.TRANSPORT_VPN) == true,
    )

    private val callback = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(n: Network) {
            worker.execute { if (tun != null) networks.available(n) }
        }
        override fun onCapabilitiesChanged(n: Network, caps: NetworkCapabilities) {
            val mobile = cellular(caps)
            worker.execute { if (tun != null) networks.capabilities(n, mobile) }
        }
        override fun onLost(n: Network) {
            worker.execute { if (tun != null) networks.lost(n) }
        }
    }

    private fun elapsed() = sessionSeconds(startTime, SystemClock.elapsedRealtime())

    private fun reportAfterReturn() {
        if (VpnState.snapshot["phase"] == "connecting") {
            VpnState.emit("connected", request, seconds = elapsed())
            show()
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == "stop") {
            worker.execute { finishSession(null, startId) }
            return START_NOT_STICKY
        }
        if (Build.VERSION.SDK_INT >= 26) {
            notifications.createNotificationChannel(NotificationChannel(
                "vpn", "PVPNASS", NotificationManager.IMPORTANCE_LOW))
        }
        val fresh = if (intent?.action == "connect") VpnState.pending.also {
            VpnState.pending = null
        } else null
        try {
            startForeground(1, notification(fresh))
        } catch (_: Exception) {
            VpnState.emit("error", fresh, "permissionDenied")
            stopSelf(startId)
            return START_NOT_STICKY
        }
        worker.execute {
            if (request != null) return@execute
            try {
                check(intent?.action != "connect" || fresh != null)
                val r = fresh ?: LastSession.read(this)
                request = r
                VpnState.emit("connecting", r)
                show()
                check(prepare(this) == null)
                VpnState.assets(this)
                require(Bridge.test(r.getString("config")))
                val mtu = r.optInt("mtu", 1500)
                require(mtu in setOf(1280, 1380, 1400, 1420, 1500))
                val builder = Builder().setSession("PVPNASS").setMtu(mtu)
                    .addAddress("172.19.0.1", 30).addAddress("fdfe:dcba:9876::1", 126)
                    .addRoute("0.0.0.0", 0).addRoute("::", 0).addDnsServer("172.19.0.2")
                    .setConfigureIntent(openApp())
                if (Build.VERSION.SDK_INT >= 29) builder.setMetered(r.optBoolean("metered", false))
                val apps = r.getJSONArray("packages")
                val only = r.getString("mode") == "allow"
                // Нельзя смешивать два списка или оставлять пустой allow (это означает «все»).
                require(!only || apps.length() > 0)
                if (!only) builder.addDisallowedApplication(packageName)
                for (i in 0 until apps.length()) {
                    val id = apps.getString(i)
                    require(id != packageName)
                    if (only) builder.addAllowedApplication(id)
                    else builder.addDisallowedApplication(id)
                }
                // Сначала обычная сеть приложения, пока собственный VPN ещё
                // не создан. Изменения после снимка придут через callback.
                val initial = runCatching { cm.activeNetwork }.getOrNull()
                val mobile = initial?.let {
                    runCatching { cellular(cm.getNetworkCapabilities(it)) }.getOrDefault(false)
                } ?: false
                tun = checkNotNull(builder.establish())
                if (initial != null) networks.start(initial, mobile)
                startTime = SystemClock.elapsedRealtime()
                runCore()
                LastSession.save(this, r)
                cm.registerDefaultNetworkCallback(callback)
                watching = true
                VpnState.refreshStats = { worker.execute { if (tun != null) sampleIn(0) } }
                sampleIn(1)
            } catch (_: android.content.pm.PackageManager.NameNotFoundException) {
                finishSession("appMissing", startId)
            } catch (_: IllegalArgumentException) {
                finishSession("unsupportedProfile", startId)
            } catch (_: Exception) {
                finishSession("connectionFailed", startId)
            }
        }
        return START_STICKY
    }

    private fun runCore() {
        Bridge.start(request!!.getString("config"), tun!!.fd.toLong(), networks.cellular)
        attempts = 0
        lastTime = SystemClock.elapsedRealtime()
        lastUp = 0
        lastDown = 0
        VpnState.emit("connected", request, seconds = elapsed())
        show()
    }

    // Держим исходный TUN открытым при смене сети. Ядро работает с дубликатом.
    private fun scheduleRestart(delay: Long) {
        retry?.cancel(false)
        VpnState.emit("connecting", request, seconds = elapsed())
        show()
        retry = worker.schedule({
            if (tun != null) {
                try {
                    Bridge.stop()
                    runCore()
                } catch (_: Exception) {
                    if (++attempts >= 4) finishSession("connectionLost")
                    else scheduleRestart(1000L shl attempts)
                }
            }
        }, delay, TimeUnit.MILLISECONDS)
    }

    // В фоне остаётся контроль ядра. Секунды и скорость считаем по
    // фактическому интервалу, поэтому при возврате таймер не отстаёт.
    private fun sampleIn(seconds: Long) {
        tick?.cancel(false)
        tick = worker.schedule({
            if (tun == null) return@schedule
            runCatching {
                report()
                sampleIn(sampleInterval(VpnState.visible, power.isInteractive,
                    LastSession.prefs(this).getBoolean("android.showSpeed", true)))
            }.onFailure { finishSession("connectionLost") }
        }, seconds, TimeUnit.SECONDS)
    }

    private fun report() {
        if (tun == null || VpnState.snapshot["phase"] != "connected") return
        val now = SystemClock.elapsedRealtime()
        val up = Bridge.queryStats(true)
        val down = Bridge.queryStats(false)
        if (up < 0 || down < 0) { scheduleRestart(1000); return }
        fun rate(delta: Long) = delta.coerceAtLeast(0) * 1000 / (now - lastTime).coerceAtLeast(1) / 1024
        val u = rate(up - lastUp)
        val d = rate(down - lastDown)
        lastTime = now
        lastUp = up
        lastDown = down
        VpnState.emit("connected", request, seconds = sessionSeconds(startTime, now), up = u, down = d)
        show(u, d)
    }

    private fun release() {
        VpnState.refreshStats = null
        lastNotification = null
        tick?.cancel(false)
        retry?.cancel(false)
        if (watching) runCatching { cm.unregisterNetworkCallback(callback) }
        watching = false
        networks.reset()
        if (tun != null) {
            runCatching { Bridge.stop() }
            runCatching { tun?.close() }
        }
        tun = null
        request = null
    }

    private fun finishSession(error: String?, id: Int? = null) {
        val old = request
        VpnState.emit("disconnecting", old)
        release()
        LastSession.prefs(this).edit().putBoolean("active", false).apply()
        stopForeground(STOP_FOREGROUND_REMOVE)
        if (id == null) stopSelf() else stopSelf(id)
        if (error == null) VpnState.emit("disconnected")
        else VpnState.emit("error", old, error)
    }

    override fun onRevoke() { worker.execute { finishSession("permissionDenied") } }
    override fun onDestroy() {
        worker.execute {
            if (request != null) {
                release()
                VpnState.emit("disconnected")
            }
        }
        super.onDestroy()
    }

    private fun openApp() = VpnWidget.shortcut(this, false)
    private fun show(up: Long? = null, down: Long? = null) {
        val prefs = LastSession.prefs(this)
        val speed = prefs.getBoolean("android.showSpeed", true)
        val next = listOf(VpnState.snapshot["phase"], request?.optLong("node"),
            if (speed) up else null, if (speed) down else null,
            prefs.getBoolean("android.showServer", true),
            prefs.getBoolean("android.showDelay", false),
            prefs.getBoolean("android.showSwitch", true))
        if (next == lastNotification) return
        notifications.notify(1, notification(request, up, down))
        lastNotification = next
    }

    @Suppress("DEPRECATION")
    private fun notification(r: JSONObject?, up: Long? = null, down: Long? = null): Notification {
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, "vpn")
            else Notification.Builder(this)
        val stop = PendingIntent.getService(this, 1,
            Intent(this, PvpnVpnService::class.java).setAction("stop"), PendingIntent.FLAG_IMMUTABLE)
        val status = if (VpnState.snapshot["phase"] == "connected") "on" else "busy"
        val prefs = LastSession.prefs(this)
        val server = if (prefs.getBoolean("android.showServer", true)) r?.optString("name") else null
        val speed = if (up == null || !prefs.getBoolean("android.showSpeed", true)) r?.optString(status)
            else r?.optString(status) + " · ↓ $down  ↑ $up " + r?.optString("unit")
        val delay = if (prefs.getBoolean("android.showDelay", false))
            r?.optString("delay")?.takeIf { it.isNotBlank() } else null
        val text = listOfNotNull(speed, delay).joinToString(" · ")
        builder.setSmallIcon(R.drawable.ic_vpn).setOnlyAlertOnce(true).setOngoing(true)
            .setContentIntent(openApp()).setContentTitle(server ?: "PVPNASS")
            .setContentText(text).setVisibility(Notification.VISIBILITY_SECRET)
        if (r != null && status == "on" && prefs.getBoolean("android.showSwitch", true)) {
            builder.addAction(R.drawable.ic_vpn, r.optString("change", getString(R.string.change_server)),
                VpnWidget.shortcut(this, true))
        }
        if (r != null) builder.addAction(R.drawable.ic_vpn, r.getString("stop"), stop)
        return builder.build()
    }
}
