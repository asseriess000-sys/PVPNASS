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
import android.view.View
import android.widget.RemoteViews

/** Состояние и явная остановка. Нет запуска VPN или данных профиля на рабочем столе. */
class VpnWidget : AppWidgetProvider() {
    @Suppress("DEPRECATION")
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != STOP) return super.onReceive(context, intent)
        // Лаунчер может показывать сохранённый виджет после блокировки или
        // пересоздания процесса. Только текущая служба выдала такой билет.
        runCatching {
            val stop = intent.getParcelableExtra<PendingIntent>("stop") ?: return
            if (currentStatus().allowWidgetStop(unlocked(context), VpnState.widgetStop == stop)) {
                stop.send()
            }
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        host = context.applicationContext
        update(context, manager, ids)
    }

    override fun onDisabled(context: Context) { host = null }

    companion object {
        private var host: Context? = null
        const val HOME = "online.pvpnass.client.HOME"
        const val SERVERS = "online.pvpnass.client.SERVERS"
        private const val STOP = "online.pvpnass.client.WIDGET_STOP"

        private fun unlocked(c: Context): Boolean {
            val gate = c.getSystemService(KeyguardManager::class.java)
            return !gate.isDeviceLocked && !gate.isKeyguardLocked
        }

        private fun currentStatus() = VpnState.snapshot.let {
            widgetStatus(it["phase"], it["proxyOnly"] == true, it["alwaysOn"] == true, it["error"])
        }

        private fun guardedStop(c: Context, stop: PendingIntent): PendingIntent =
            PendingIntent.getBroadcast(c, 22, Intent(c, VpnWidget::class.java)
                .setAction(STOP).putExtra("stop", stop),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_CANCEL_CURRENT)

        // true означает лишь передачу запроса лаунчеру. Решение принимает
        // пользователь в системном диалоге. Ни профиль, ни ссылки не нужны.
        fun requestPin(activity: Activity): Boolean = runCatching {
            if (Build.VERSION.SDK_INT < 26 || !canPinWidget(Build.VERSION.SDK_INT,
                !activity.isFinishing && !activity.isDestroyed, activity.hasWindowFocus(), unlocked(activity))) {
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
            val ids = manager.getAppWidgetIds(ComponentName(c, VpnWidget::class.java))
            host = if (ids.isEmpty()) null else c.applicationContext
            update(c, manager, ids)
        }

        fun changed(context: Context? = host) {
            if (context != null) runCatching { refresh(context) }
        }

        private fun update(c: Context, manager: AppWidgetManager, ids: IntArray) {
            if (ids.isEmpty()) return
            val list = LastSession.prefs(c).getBoolean("android.widgetServers", false)
            val views = RemoteViews(c.packageName, R.layout.vpn_widget)
            val status = currentStatus()
            val text = c.getString(when (status) {
                WidgetStatus.VPN -> R.string.widget_vpn
                WidgetStatus.PROXY -> R.string.widget_proxy
                WidgetStatus.MANAGED -> R.string.widget_managed
                WidgetStatus.BUSY -> R.string.widget_busy
                WidgetStatus.BLOCKED -> R.string.widget_blocked
                WidgetStatus.ERROR -> R.string.widget_error
                WidgetStatus.OFF -> R.string.widget_off
            })
            val target = c.getString(if (list) R.string.widget_list else R.string.widget_home)
            views.setTextViewText(R.id.widget_detail, text)
            views.setContentDescription(R.id.widget_card, "PVPNASS · $text · $target")
            views.setOnClickPendingIntent(R.id.widget_card, shortcut(c, list))
            val stop = VpnState.widgetStop?.takeIf { status.canStop }
            views.setViewVisibility(R.id.widget_icon, if (stop == null) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.widget_stop, if (stop == null) View.GONE else View.VISIBLE)
            views.setOnClickPendingIntent(R.id.widget_stop, stop?.let { guardedStop(c, it) })
            manager.updateAppWidget(ids, views)
        }
    }
}
