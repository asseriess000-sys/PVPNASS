package online.pvpnass.client

import android.Manifest
import android.app.Activity
import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.ParcelFileDescriptor
import android.os.PowerManager
import android.provider.Settings
import android.system.Os
import android.system.OsConstants
import android.system.StructPollfd
import io.flutter.plugin.common.MethodChannel

internal object AndroidBackground {
    val events = BackgroundEvents()
    private val xiaomi get() = isXiaomi(Build.MANUFACTURER, Build.BRAND)

    // Проверяем только ошибки файлового дескриптора. Нулевой тайм-аут,
    // нет чтения пакетов из TUN параллельно с Xray.
    fun descriptor(tun: ParcelFileDescriptor?): Boolean? {
        if (tun == null) return false
        val descriptor = try {
            tun.fileDescriptor
        } catch (_: IllegalStateException) {
            return false
        }
        if (!descriptor.valid()) return false
        return runCatching {
            val entry = StructPollfd().apply { fd = descriptor }
            Os.poll(arrayOf(entry), 0)
            entry.revents.toInt() and (OsConstants.POLLERR or OsConstants.POLLHUP or
                OsConstants.POLLNVAL) == 0
        }.getOrNull()
    }

    private fun notifications(c: Context): String? {
        val manager = c.getSystemService(NotificationManager::class.java)
        val allowed = runCatching {
            (Build.VERSION.SDK_INT < 33 || c.checkSelfPermission(
                Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED) &&
                manager.areNotificationsEnabled()
        }.getOrNull()
        val channel = runCatching {
            // Канал создаётся только при первом запуске службы.
            Build.VERSION.SDK_INT < 26 ||
                manager.getNotificationChannel("vpn")?.importance != NotificationManager.IMPORTANCE_NONE
        }.getOrNull()
        return notificationAccess(allowed, channel)
    }

    fun mayNotify(c: Context) = notifications(c) == "allowed"

    // Уведомление с тем же текстом обычно не обновляется. Если при
    // запуске службы оно было запрещено, покажем его при первом разрешении.
    // Регистрация, проверка и снятие выполняются в одной очереди службы.
    fun observeNotifications(c: Context, granted: () -> Unit) {
        val review = NotificationReview()
        review.observe(notifications(c))
        VpnState.reviewNotifications = { access ->
            if (review.observe(access)) granted()
        }
    }

    fun onReturn(context: Context) {
        val c = context.applicationContext
        VpnState.worker.execute { VpnState.reviewNotifications?.invoke(notifications(c)) }
    }

    private data class Exit(val event: String, val time: Long)

    private fun lastExit(c: Context): Exit? {
        if (Build.VERSION.SDK_INT < 30) return null
        return runCatching {
            // Сбой короткой проверки в :probe нельзя приписывать VPN.
            // ОС может не предоставлять историю. Описание и trace не читаем.
            val info = c.getSystemService(ActivityManager::class.java)
                .getHistoricalProcessExitReasons(c.packageName, 0, 20)
                .firstOrNull { it.processName == c.packageName } ?: return null
            val event = when (info.reason) {
                ApplicationExitInfo.REASON_LOW_MEMORY -> "MEMORY"
                ApplicationExitInfo.REASON_CRASH, ApplicationExitInfo.REASON_CRASH_NATIVE -> "CRASH"
                ApplicationExitInfo.REASON_ANR -> "ANR"
                ApplicationExitInfo.REASON_PERMISSION_CHANGE -> "PERMISSION"
                ApplicationExitInfo.REASON_PACKAGE_UPDATED -> "UPDATE"
                ApplicationExitInfo.REASON_USER_REQUESTED -> "USER"
                else -> "OTHER"
            }
            Exit(event, info.timestamp)
        }.getOrNull()
    }

    fun userExit(c: Context): Long? = lastExit(c)?.takeIf { it.event == "USER" }?.time

    fun read(context: Context, result: MethodChannel.Result) {
        val c = context.applicationContext
        VpnState.worker.execute {
            // Не вызываем VpnService.prepare при просмотре. Оно само может
            // отозвать право у другого VPN. Согласие подтверждается действующим
            // интерфейсом, а при новом запуске проверяется нажатие «Подключить».
            val state = VpnState.snapshot
            val status = runCatching { VpnState.background?.invoke() }.getOrNull()
            val service = VpnState.background != null
            val uncertain = VpnState.cleanup.failed
            val proxyOnly = state["proxyOnly"] == true
            val plan = VpnState.plans.describe() + mapOf(
                "node" to state["node"],
                "stopEpoch" to state["stopEpoch"],
                "sessionSeq" to state["sessionSeq"],
                "available" to (state["phase"] == "connected" && !proxyOnly &&
                    !uncertain && state["localProxy"] != true && status?.get("tun") == true &&
                    status["core"] == true && VpnState.switchVpn != null),
            )
            val notificationId = if (proxyOnly) 2 else 1
            val sampledAt = System.currentTimeMillis()
            VpnState.probes.execute {
                val power = c.getSystemService(PowerManager::class.java)
                val exit = lastExit(c)
                val data = mapOf(
                    "sampledAt" to sampledAt,
                    "xiaomi" to xiaomi,
                    "service" to service.takeUnless { uncertain },
                    "proxyOnly" to proxyOnly,
                    "vpn" to vpnConsent(proxyOnly, service, status?.get("tun"), state["error"]),
                    "core" to if (service || uncertain) status?.get("core") else false,
                    "tun" to if (service || uncertain) status?.get("tun") else false,
                    "network" to status?.get("network"),
                    "notifications" to notifications(c),
                    "wifiReminder" to WifiNotice.enabled(c),
                    "plan" to plan,
                    "posted" to runCatching {
                        c.getSystemService(NotificationManager::class.java).activeNotifications
                            .any { it.id == notificationId && it.packageName == c.packageName }
                    }.getOrNull(),
                    "exempt" to runCatching { power.isIgnoringBatteryOptimizations(c.packageName) }.getOrNull(),
                    "saving" to runCatching { power.isPowerSaveMode }.getOrNull(),
                    "restricted" to if (Build.VERSION.SDK_INT >= 28) runCatching {
                        c.getSystemService(ActivityManager::class.java).isBackgroundRestricted
                    }.getOrNull() else null,
                    "events" to events.recent(),
                    "exit" to exit?.let { mapOf("event" to it.event, "time" to it.time) },
                )
                VpnState.main.post { result.success(data) }
            }
        }
    }

    fun open(activity: Activity, action: String?): String? {
        val access = if (action == "notifications") notifications(activity) else null
        if (access == "appBlocked" || access == "channelBlocked") {
            VpnState.worker.execute { VpnState.reviewNotifications?.invoke(access) }
        }
        val pages = settingsPages(action, xiaomi, Build.VERSION.SDK_INT, access == "channelBlocked")
        for (page in pages) {
            val destination = when (page) {
                SettingsPage.VPN -> Intent(Settings.ACTION_VPN_SETTINGS)
                SettingsPage.CHANNEL -> Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName)
                    .putExtra(Settings.EXTRA_CHANNEL_ID, "vpn")
                SettingsPage.NOTIFICATIONS -> Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName)
                SettingsPage.BATTERY -> Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                SettingsPage.XIAOMI_AUTOSTART -> Intent().setClassName(
                    "com.miui.securitycenter", "com.miui.permcenter.autostart.AutoStartManagementActivity")
                SettingsPage.APP -> Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.fromParts("package", activity.packageName, null))
            }
            if (runCatching { activity.startActivity(destination) }.isSuccess) {
                return if (page == SettingsPage.APP && !(xiaomi && action == "battery")) "app" else "opened"
            }
        }
        return null
    }
}
