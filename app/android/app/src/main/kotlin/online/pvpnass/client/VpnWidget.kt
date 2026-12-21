package online.pvpnass.client

import android.app.Activity
import android.app.KeyguardManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.widget.RemoteViews

/** A navigation shortcut. No VPN start, credentials or profile names on the launcher. */
class VpnWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        update(context, manager, ids)
    }

    companion object {
        const val HOME = "online.pvpnass.client.HOME"
        const val SERVERS = "online.pvpnass.client.SERVERS"

        // true означает лишь передачу запроса лаунчеру. Решение принимает
        // пользователь в системном диалоге. Ни профиль, ни ссылки не нужны.
        fun requestPin(activity: Activity): Boolean = runCatching {
            if (Build.VERSION.SDK_INT < 26 || activity.isFinishing || activity.isDestroyed ||
                !activity.hasWindowFocus() ||
                activity.getSystemService(KeyguardManager::class.java).isKeyguardLocked) {
                return@runCatching false
            }
            val manager = AppWidgetManager.getInstance(activity) ?: return@runCatching false
            manager.isRequestPinAppWidgetSupported && manager.requestPinAppWidget(
                ComponentName(activity, VpnWidget::class.java), null, null)
        }.getOrDefault(false)

        fun shortcut(c: Context, servers: Boolean): PendingIntent {
            val intent = Intent(c, MainActivity::class.java)
                .setAction(if (servers) SERVERS else HOME)
                .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            return PendingIntent.getActivity(c, if (servers) 21 else 20, intent, PendingIntent.FLAG_IMMUTABLE)
        }

        fun refresh(c: Context) {
            val manager = AppWidgetManager.getInstance(c) ?: return
            update(c, manager, manager.getAppWidgetIds(ComponentName(c, VpnWidget::class.java)))
        }

        private fun update(c: Context, manager: AppWidgetManager, ids: IntArray) {
            if (ids.isEmpty()) return
            val list = LastSession.prefs(c).getBoolean("android.widgetServers", false)
            val views = RemoteViews(c.packageName, R.layout.vpn_widget)
            views.setTextViewText(R.id.widget_detail, c.getString(if (list) R.string.widget_list else R.string.widget_home))
            views.setOnClickPendingIntent(R.id.widget_card, shortcut(c, list))
            manager.updateAppWidget(ids, views)
        }
    }
}
