package online.pvpnass.client

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

internal object AppAppearance {
    private val icons = listOf("ClassicIcon", "AuroraIcon", "MintIcon")

    fun register(c: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, "pvpnass/preferences").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "pairNetwork" -> PairNetwork.read(c, call.arguments, result)
                    "icon" -> result.success(active(c))
                    "setIcon" -> {
                        val index = requireNotNull(call.arguments as? Int)
                        require(index in icons.indices)
                        change(c, index)
                        result.success(active(c))
                    }
                    "refreshed" -> result.success(notify(c, requireNotNull(call.argument<String>("title")),
                        requireNotNull(call.argument<String>("message"))))
                    else -> result.notImplemented()
                }
            } catch (_: Exception) {
                result.error("unavailable", null, null)
            }
        }
    }

    private fun component(c: Context, i: Int) = ComponentName(c.packageName, c.packageName + "." + icons[i])
    private fun active(c: Context) = icons.indices.firstOrNull {
        when (c.packageManager.getComponentEnabledSetting(component(c, it))) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
            PackageManager.COMPONENT_ENABLED_STATE_DEFAULT -> it == 0
            else -> false
        }
    } ?: 0

    private fun change(c: Context, index: Int) {
        val pm = c.packageManager
        fun state(i: Int) = if (i == index) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                            else PackageManager.COMPONENT_ENABLED_STATE_DISABLED
        if (Build.VERSION.SDK_INT >= 33) {
            pm.setComponentEnabledSettings(icons.indices.map {
                PackageManager.ComponentEnabledSetting(component(c, it), state(it), PackageManager.DONT_KILL_APP)
            })
        } else {
            // До Android 13 сначала включаем новый ярлык. Даже при прерывании
            // операции на устройстве остаётся доступный вход в приложение.
            for (i in listOf(index) + icons.indices.filter { it != index }) {
                pm.setComponentEnabledSetting(component(c, i), state(i), PackageManager.DONT_KILL_APP)
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun notify(c: Context, title: String, message: String): Boolean {
        val manager = c.getSystemService(NotificationManager::class.java)
        if (!manager.areNotificationsEnabled()) return false
        val id = "subscriptions"
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(NotificationChannel(id, title, NotificationManager.IMPORTANCE_LOW))
            if (manager.getNotificationChannel(id)?.importance == NotificationManager.IMPORTANCE_NONE) return false
            Notification.Builder(c, id)
        } else Notification.Builder(c)
        val open = PendingIntent.getActivity(c, 612, Intent(c, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        manager.notify(612, builder.setSmallIcon(R.drawable.ic_vpn).setContentTitle(title)
            .setContentText(message).setContentIntent(open).setAutoCancel(true)
            .setVisibility(Notification.VISIBILITY_PRIVATE).build())
        return true
    }
}
