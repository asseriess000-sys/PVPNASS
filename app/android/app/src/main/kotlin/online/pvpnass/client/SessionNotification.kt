package online.pvpnass.client

import android.app.Notification
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.os.Build
import org.json.JSONObject

@Suppress("DEPRECATION")
internal fun Service.notification(r: JSONObject?, up: Long? = null, down: Long? = null, ticket: Int = 0): Notification {
    val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, "vpn")
        else Notification.Builder(this)
    if (Build.VERSION.SDK_INT >= 31) {
        builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
    }
    val stop = PendingIntent.getService(this, ticket,
        Intent(this, javaClass).setAction("stop").putExtra("ticket", ticket), PendingIntent.FLAG_IMMUTABLE)
    val status = if (VpnState.snapshot["phase"] == "connected") "on" else "busy"
    val prefs = LastSession.prefs(this)
    val server = if (prefs.getBoolean("android.showServer", true)) r?.optString("name") else null
    val speed = if (up == null || !prefs.getBoolean("android.showSpeed", true)) r?.optString(status)
        else r?.optString(status) + " · ↓ $down  ↑ $up " + r?.optString("unit")
    val delay = if (prefs.getBoolean("android.showDelay", false))
        r?.optString("delay")?.takeIf { it.isNotBlank() } else null
    val text = listOfNotNull(speed, delay).joinToString(" · ")
    builder.setSmallIcon(R.drawable.ic_vpn).setOnlyAlertOnce(true).setOngoing(true)
        .setContentIntent(VpnWidget.shortcut(this, false)).setContentTitle(server ?: "PVPNASS")
        .setContentText(text).setVisibility(Notification.VISIBILITY_SECRET)
    if (r != null && status == "on" && prefs.getBoolean("android.showSwitch", true)) {
        builder.addAction(R.drawable.ic_vpn, r.optString("change", getString(R.string.change_server)),
            VpnWidget.shortcut(this, true))
    }
    if (r != null) builder.addAction(R.drawable.ic_vpn, r.getString("stop"), stop)
    return builder.build()
}
