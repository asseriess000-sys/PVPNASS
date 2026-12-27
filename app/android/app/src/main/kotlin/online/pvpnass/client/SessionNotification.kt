package online.pvpnass.client

import android.app.Notification
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.drawable.Icon
import android.os.Build
import android.provider.Settings
import org.json.JSONObject

internal fun SharedPreferences.usesSpeed(): Boolean =
    getBoolean("android.showSpeed", true) || getBoolean("android.showSpeedIcon", false)

private fun speedIcon(r: JSONObject, up: Long, down: Long): Icon {
    val (value, unit) = speedLabel(up, down)
    val label = when (unit) {
        1 -> r.optString("unitMiB")
        2 -> r.optString("unitGiB")
        else -> r.optString("unit")
    }
    val bitmap = Bitmap.createBitmap(96, 96, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    val ink = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.WHITE
        textAlign = Paint.Align.CENTER
        typeface = Typeface.DEFAULT_BOLD
    }
    fun row(text: String, size: Float, y: Float) {
        ink.textSize = size
        val width = ink.measureText(text)
        if (width > 92f) ink.textSize *= 92f / width
        canvas.drawText(text, 48f, y, ink)
    }
    row(value, 60f, 50f)
    row(label, 33f, 86f)
    return Icon.createWithBitmap(bitmap)
}

// Виджет и уведомление отключают строго один и тот же сеанс.
internal fun Service.stopAction(ticket: Int): PendingIntent =
    PendingIntent.getService(this, ticket, Intent(this, javaClass)
        .setAction("stop").putExtra("ticket", ticket), PendingIntent.FLAG_IMMUTABLE)

@Suppress("DEPRECATION")
internal fun Service.notification(r: JSONObject?, up: Long? = null, down: Long? = null, ticket: Int = 0): Notification {
    val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, "vpn")
        else Notification.Builder(this)
    if (Build.VERSION.SDK_INT >= 31) {
        builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
    }
    val status = if (VpnState.snapshot["phase"] == "connected") "on" else "busy"
    val prefs = LastSession.prefs(this)
    val server = if (prefs.getBoolean("android.showServer", true)) r?.optString("name") else null
    val speed = if (VpnState.snapshot["error"] != null) VpnState.tileStatus
        else if (up == null || !prefs.getBoolean("android.showSpeed", true)) r?.optString(status)
        else r?.optString(status) + " · ↓ $down  ↑ $up " + r?.optString("unit")
    val delay = if (prefs.getBoolean("android.showDelay", false))
        r?.optString("delay")?.takeIf { it.isNotBlank() } else null
    val text = listOfNotNull(speed, delay).joinToString(" · ")
    builder.setSmallIcon(R.drawable.ic_vpn).setOnlyAlertOnce(true).setOngoing(true)
        .setContentIntent(VpnWidget.shortcut(this, false)).setContentTitle(server ?: "PVPNASS")
        .setContentText(text).setVisibility(Notification.VISIBILITY_SECRET)
    if (status == "on" && up != null && down != null && r != null &&
        r.has("unitMiB") && prefs.getBoolean("android.showSpeedIcon", false)) {
        runCatching { builder.setSmallIcon(speedIcon(r, up, down)) }
    }
    if (r != null && status == "on" && prefs.getBoolean("android.showSwitch", true)) {
        builder.addAction(R.drawable.ic_vpn, r.optString("change", getString(R.string.change_server)),
            VpnWidget.shortcut(this, true))
    }
    if (r != null) {
        if (useVpnSettings(VpnState.alwaysOn, r.optString("mode") == "proxy", true)) {
            val settings = PendingIntent.getActivity(this, 25, Intent(Settings.ACTION_VPN_SETTINGS)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK), PendingIntent.FLAG_IMMUTABLE)
            builder.addAction(R.drawable.ic_vpn, r.optString("vpnSettings", getString(R.string.vpn_settings)), settings)
        } else {
            builder.addAction(R.drawable.ic_vpn, r.getString("stop"), stopAction(ticket))
        }
    }
    return builder.build()
}
