package online.pvpnass.client

import android.app.Notification
import android.app.NotificationManager
import android.content.Context
import android.net.NetworkCapabilities
import android.os.Build
import android.os.SystemClock

// Используем уже выбранную сеть службы. Нет чтения SSID, доступа
// к геолокации, сетевых запросов, запуска или выбора сервера в фоне.
internal class WifiNotice(private val c: Context) {
    private val policy = WifiReminder()

    @Suppress("DEPRECATION")
    fun connected(caps: NetworkCapabilities?) {
        val wifi = caps?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
        val mobile = caps?.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) == true
        val vpn = caps?.hasTransport(NetworkCapabilities.TRANSPORT_VPN) == true
        if (!wifi || mobile || vpn) dismiss(c)
        if (!policy.arrive(mobile, wifi, vpn, enabled(c), SystemClock.elapsedRealtime())) return
        if (!AndroidBackground.mayNotify(c) || VpnState.snapshot["phase"] != "connected") return
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            Notification.Builder(c, "vpn").setTimeoutAfter(120_000L)
        } else Notification.Builder(c)
        val prompt = c.getString(R.string.wifi_reminder)
        val notification = builder.setSmallIcon(R.drawable.ic_vpn)
            .setContentTitle("PVPNASS").setContentText(prompt)
            .setStyle(Notification.BigTextStyle().bigText(prompt))
            .setVisibility(Notification.VISIBILITY_SECRET)
            .setOnlyAlertOnce(true).setAutoCancel(true)
            .setContentIntent(VpnWidget.shortcut(c, servers = true)).build()
        synchronized(WifiNotice::class.java) {
            if (enabled(c)) c.getSystemService(NotificationManager::class.java).notify(ID, notification)
        }
    }

    fun close() {
        policy.close()
        dismiss(c)
    }

    companion object {
        private const val ID = 613
        private const val KEY = "android.wifiReminder"

        fun enabled(c: Context) = LastSession.prefs(c).getBoolean(KEY, false)

        fun dismiss(c: Context) {
            runCatching { c.getSystemService(NotificationManager::class.java).cancel(ID) }
        }

        fun save(c: Context, value: Boolean): Boolean = synchronized(WifiNotice::class.java) {
            if (value && !AndroidBackground.mayNotify(c)) return false
            LastSession.prefs(c).edit().putBoolean(KEY, value).apply()
            if (!value) dismiss(c)
            true
        }
    }
}
