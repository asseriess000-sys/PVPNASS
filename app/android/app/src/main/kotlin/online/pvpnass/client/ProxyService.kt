package online.pvpnass.client

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.os.Build
import android.os.PowerManager
import android.os.SystemClock
import bridge.Bridge
import org.json.JSONObject
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit

// Не VpnService. Не запрашиваем VPN-доступ, не меняем маршруты телефона
// и не подменяем активную сеть процесса. После потери процесса открыть
// порты заново можно только с новой парой доступа, полученной от Flutter.
class ProxyService : Service() {
    private val worker = VpnState.worker
    private val notifications by lazy { getSystemService(NotificationManager::class.java) }
    private val power by lazy { getSystemService(PowerManager::class.java) }
    @Volatile private var ticket = 0
    private var request: JSONObject? = null
    private var running = false
    private var attempted = false
    private var tick: ScheduledFuture<*>? = null
    private var startTime = 0L
    private var lastTime = 0L
    private var lastUp = 0L
    private var lastDown = 0L
    private var lastDisplay: List<Any>? = null

    override fun onBind(intent: Intent?) = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (VpnState.cleanup.failed || intent == null || !VpnState.proxyOnly) {
            stopSelf(startId)
            return START_NOT_STICKY
        }
        if (intent.action == "stop") {
            // Старая кнопка в шторке не должна гасить новый сеанс.
            if (intent.getIntExtra("ticket", ticket) != ticket) return START_NOT_STICKY
            VpnState.stop(intent.getBooleanExtra("managed", false))
            val current = ticket
            worker.execute {
                if (ticket == current && VpnState.proxyOnly) finish(null)
            }
            return START_NOT_STICKY
        }
        val r = VpnState.pending
        if (intent.action != "connect" || r == null || r.optString("mode") != "proxy") {
            if (ticket == 0) stopSelf(startId)
            return START_NOT_STICKY
        }
        VpnState.pending = null
        val epoch = intent.getLongExtra("stopEpoch", VpnState.stops.current)
        ticket = SystemClock.elapsedRealtimeNanos().toInt() or 1
        try {
            if (Build.VERSION.SDK_INT >= 26) {
                notifications.createNotificationChannel(NotificationChannel(
                    "vpn", "PVPNASS", NotificationManager.IMPORTANCE_LOW))
            }
            startForeground(2, notification(r, ticket = ticket))
            VpnState.widgetStop = runCatching { stopAction(ticket) }.getOrNull()
            VpnWidget.changed(applicationContext)
        } catch (_: Exception) {
            ticket = 0
            VpnState.emit("error", r, "connectionFailed")
            stopSelf(startId)
            return START_NOT_STICKY
        }
        worker.execute {
            request = r
            try {
                if (!VpnState.stops.accepts(epoch)) return@execute finish(null)
                val profile = AndroidPolicy.prepareProxy(this, r, starting = true)
                    ?: return@execute finish("unsupportedProfile")
                // Данные профиля нужны до запуска. В памяти службы остаются
                // только подписи для уведомления и локальные данные доступа.
                r.remove("config")
                val local = checkNotNull(AndroidPolicy.proxyAccess(profile.access()))
                if (!VpnState.stops.accepts(epoch)) return@execute finish(null)
                AndroidPolicy.configure(r)
                attempted = true
                val error = profile.start()
                if (error.isNotEmpty()) return@execute finish(error)
                running = true
                if (!VpnState.stops.accepts(epoch)) return@execute finish(null)
                LastSession.clear(this)
                startTime = SystemClock.elapsedRealtime()
                lastTime = startTime
                lastUp = 0
                lastDown = 0
                VpnState.proxyAccess = local
                VpnState.refreshStats = { worker.execute { if (running) sampleIn(0) } }
                VpnState.background = {
                    mapOf("tun" to false, "core" to (running && Bridge.isRunning()))
                }
                AndroidBackground.observeNotifications(this) {
                    lastDisplay = null
                    show(null, null)
                }
                VpnState.emit("connected", r)
                show(null, null)
                sampleIn(1)
            } catch (_: Exception) {
                finish("connectionFailed")
            }
        }
        return START_NOT_STICKY
    }

    private fun sampleIn(seconds: Long) {
        tick?.cancel(false)
        tick = worker.schedule({
            if (!running) return@schedule
            try {
                val now = SystemClock.elapsedRealtime()
                val up = Bridge.queryStats(true)
                val down = Bridge.queryStats(false)
                check(up >= 0 && down >= 0)
                fun rate(bytes: Long) = bytes.coerceAtLeast(0) * 1000 / (now - lastTime).coerceAtLeast(1) / 1024
                val u = rate(up - lastUp)
                val d = rate(down - lastDown)
                lastTime = now
                lastUp = up
                lastDown = down
                VpnState.emit("connected", request, seconds = sessionSeconds(startTime, now),
                    up = u, down = d, sentBytes = up, receivedBytes = down)
                show(u, d)
                sampleIn(sampleInterval(VpnState.visible, power.isInteractive,
                    LastSession.prefs(this).usesSpeed()))
            } catch (_: Exception) {
                finish("connectionLost")
            }
        }, seconds, TimeUnit.SECONDS)
    }

    private fun show(up: Long?, down: Long?) {
        val prefs = LastSession.prefs(this)
        val speed = prefs.usesSpeed()
        val next = listOf(prefs.getBoolean("android.showSpeed", true),
            prefs.getBoolean("android.showSpeedIcon", false),
            if (speed) up ?: -1L else 0L, if (speed) down ?: -1L else 0L,
            prefs.getBoolean("android.showServer", true), prefs.getBoolean("android.showDelay", false),
            prefs.getBoolean("android.showSwitch", true))
        if (next != lastDisplay && refreshNotification {
                notifications.notify(2, notification(request, up, down, ticket))
            }) lastDisplay = next
    }

    private fun finish(error: String?) {
        val old = request
        if (running) VpnState.finishCounters()
        if (old != null) VpnState.emit("disconnecting", old)
        VpnState.proxyAccess = null
        VpnState.refreshStats = null
        VpnState.background = null
        VpnState.reviewNotifications = null
        VpnState.widgetStop = null
        tick?.cancel(false)
        tick = null
        lastDisplay = null
        runCatching { ProxyShare.stop() }
        if (attempted) VpnState.cleanup.release({ Bridge.stop() })
        attempted = false
        running = false
        request = null
        ticket = 0
        stopForeground(STOP_FOREGROUND_REMOVE)
        // Пока не отправлено последнее событие, новое подключение невозможно.
        // Закрываем службу и при двух быстрых нажатиях кнопки остановки.
        stopSelf()
        if (error == null) VpnState.emit("disconnected")
        else VpnState.emit("error", old, error)
    }

    override fun onDestroy() {
        worker.execute { if (request != null) finish(null) }
        super.onDestroy()
    }
}
