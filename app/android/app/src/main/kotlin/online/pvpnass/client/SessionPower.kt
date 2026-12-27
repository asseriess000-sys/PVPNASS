package online.pvpnass.client

import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.VpnService
import android.os.Build
import android.os.PowerManager
import android.os.SystemClock
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit

// Один экземпляр на один VPN, операции только в общей очереди службы.
internal class SessionPower(
    private val vpn: VpnService,
    awake: Boolean,
    stopOnLock: Boolean,
    private val stop: () -> Unit,
) {
    private val policy = PowerSchedule(awake, stopOnLock, Build.VERSION.SDK_INT)
    private val power = vpn.getSystemService(PowerManager::class.java)
    private val keyguard = vpn.getSystemService(KeyguardManager::class.java)
    private var wake: PowerManager.WakeLock? = null
    private var receiver: BroadcastReceiver? = null
    private var pendingCheck: ScheduledFuture<*>? = null

    fun start() {
        if (policy.awake) {
            wake = runCatching {
                power.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "PVPNASS:VPN").apply {
                    setReferenceCounted(false)
                }
            }.getOrNull()
        } else if (policy.listen) {
            val listener = object : BroadcastReceiver() {
                override fun onReceive(context: Context, intent: Intent) {
                    if (intent.action != Intent.ACTION_SCREEN_OFF) return
                    // Событие выключения экрана порой опережает блокировку.
                    // Если Android ждёт дольше, её заметит штатный опрос.
                    VpnState.worker.execute {
                        if (receiver !== this) return@execute
                        pendingCheck?.cancel(false)
                        pendingCheck = VpnState.worker.schedule({ checkScreen() }, 500, TimeUnit.MILLISECONDS)
                    }
                }
            }
            receiver = listener
            val filter = IntentFilter(Intent.ACTION_SCREEN_OFF)
            if (Build.VERSION.SDK_INT >= 33) {
                vpn.registerReceiver(listener, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("DEPRECATION")
                vpn.registerReceiver(listener, filter)
            }
        }
    }

    fun checkScreen(): Boolean {
        if (receiver == null || Build.VERSION.SDK_INT < 29) return false
        val locked = policy.shouldStop(
            interactive = { power.isInteractive },
            locked = { if (keyguard.isDeviceSecure) keyguard.isDeviceLocked else keyguard.isKeyguardLocked },
            alwaysOn = { vpn.isAlwaysOn },
            lockdown = { vpn.isLockdownEnabled },
        )
        if (locked) stop()
        return locked
    }

    fun update(running: Boolean) {
        val lock = wake ?: return
        // Если очередь службы неожиданно остановится, ОС сама отпустит CPU.
        // Без сети и при перезапуске ядра удержание также не требуется.
        val now = SystemClock.elapsedRealtime()
        when (policy.update(running, lock.isHeld, now)) {
            PowerSchedule.Action.ACQUIRE -> runCatching { lock.acquire(policy.remaining(now)) }
            PowerSchedule.Action.RELEASE -> runCatching { lock.release() }
            PowerSchedule.Action.KEEP -> Unit
        }
    }

    fun close() {
        policy.close()
        pendingCheck?.cancel(false)
        pendingCheck = null
        val previous = receiver
        receiver = null
        if (previous != null) runCatching { vpn.unregisterReceiver(previous) }
        runCatching { update(false) }
        wake = null
    }
}
