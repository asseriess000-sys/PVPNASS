package online.pvpnass.client

// После неудачного close() повторный вызов для уже пустого поля ничего
// не доказывает. Новый сеанс разрешает только новый процесс приложения.
internal class SessionCleanup {
    @Volatile var failed = false
        private set

    fun release(core: () -> Unit, tunnel: () -> Unit = {}): Boolean {
        try { core() } catch (_: Exception) { failed = true }
        try { tunnel() } catch (_: Exception) { failed = true }
        return !failed
    }
}

internal fun vpnConsent(proxyOnly: Boolean, service: Boolean, tun: Boolean?, error: Any?) = when {
    proxyOnly -> null
    error == "permissionRevoked" -> false
    service && tun == true -> true
    error == "permissionDenied" -> false
    else -> null
}

// Доступ к уведомлениям приложения и доступ к каналу VPN независимы.
// Неизвестный ответ Android не является согласием.
internal fun notificationAccess(app: Boolean?, channel: Boolean?): String? = when {
    app == false -> "appBlocked"
    channel == false -> "channelBlocked"
    app == true && channel == true -> "allowed"
    else -> null
}

// Хранится только в течение одной службы. Не публикуем уведомление
// повторно при каждом открытии приложения, например после его смахивания.
internal class NotificationReview {
    private var blocked = false

    fun observe(access: String?): Boolean {
        val restored = blocked && access == "allowed"
        when (access) {
            "allowed" -> blocked = false
            "appBlocked", "channelBlocked" -> blocked = true
        }
        return restored
    }
}

internal fun isXiaomi(manufacturer: String, brand: String) =
    listOf("xiaomi", "redmi", "poco").any {
        manufacturer.equals(it, ignoreCase = true) || brand.equals(it, ignoreCase = true)
    }

internal enum class SettingsPage { VPN, NOTIFICATIONS, CHANNEL, BATTERY, XIAOMI_AUTOSTART, APP }

// Принимаем только фиксированные назначения. Ни URI, ни имя пакета, ни
// действие для произвольного Intent не поступают с экрана Flutter.
internal fun settingsPages(action: String?, xiaomi: Boolean, sdk: Int, channelBlocked: Boolean) =
    when (action) {
        "app" -> listOf(SettingsPage.APP)
        "vpn" -> listOf(SettingsPage.VPN, SettingsPage.APP)
        "notifications" -> buildList {
            if (sdk >= 26) {
                if (channelBlocked) add(SettingsPage.CHANNEL)
                add(SettingsPage.NOTIFICATIONS)
            }
            add(SettingsPage.APP)
        }
        "battery" -> if (xiaomi) listOf(SettingsPage.APP)
            else listOf(SettingsPage.BATTERY, SettingsPage.APP)
        "autostart" -> if (xiaomi) listOf(SettingsPage.XIAOMI_AUTOSTART, SettingsPage.APP)
            else listOf(SettingsPage.APP)
        else -> emptyList()
    }

// При запуске без окна останавливаемся при признаках ручного завершения.
// Старая причина завершения не отменяет более позднее явное подключение.
internal fun mayRestore(active: Boolean, usable: Boolean, since: Long, userExit: Long?) =
    active && usable && (userExit == null || userExit < since)

// Обычная смена сети происходит внутри работающей службы. Этот отдельный
// предел относится только к повторному запуску процесса по START_STICKY.
internal data class RestartWindow(val since: Long, val count: Int) {
    fun take(now: Long): RestartWindow? = when {
        count == 0 || now - since >= 600_000 -> RestartWindow(now, 1)
        count == 1 -> copy(count = 2)
        else -> null
    }
}

internal fun tileActive(phase: Any?) = phase == "connected"

internal fun canPinWidget(sdk: Int, alive: Boolean, focused: Boolean, unlocked: Boolean) =
    sdk >= 26 && alive && focused && unlocked

internal enum class WidgetStatus {
    OFF, BUSY, VPN, PROXY, MANAGED, BLOCKED, ERROR;
    val canStop get() = this == VPN || this == PROXY || this == BLOCKED
    fun allowWidgetStop(unlocked: Boolean, sameSession: Boolean) = canStop && unlocked && sameSession
}

internal fun widgetStatus(phase: Any?, proxy: Boolean, managed: Boolean, error: Any? = null) = when {
    // При неудачной смене держим TUN до явной остановки. У окончательно
    // остановленной службы с ошибкой освобождения повторной команды нет.
    phase == "connecting" && !proxy && !managed &&
        (error == "trafficBlocked" || error == "cleanupFailed") -> WidgetStatus.BLOCKED
    error != null -> WidgetStatus.ERROR
    phase == "connected" -> when {
        proxy -> WidgetStatus.PROXY
        managed -> WidgetStatus.MANAGED
        else -> WidgetStatus.VPN
    }
    phase == "connecting" || phase == "disconnecting" -> WidgetStatus.BUSY
    phase == "disconnected" -> WidgetStatus.OFF
    else -> WidgetStatus.ERROR
}

// Срабатывает только после завершившегося перехода. Повторные сообщения
// Android, дребезг при слабом Wi-Fi и холодный старт не требуют подсказки.
internal class WifiReminder {
    private var wasMobile = false
    private var shown: Long? = null

    fun arrive(mobile: Boolean, wifi: Boolean, vpn: Boolean, enabled: Boolean, now: Long): Boolean {
        val changed = wasMobile && !mobile && wifi && !vpn
        wasMobile = mobile && !wifi && !vpn
        if (!changed || !enabled || shown?.let { now - it < 120_000L } == true) return false
        shown = now
        return true
    }

    fun close() {
        wasMobile = false
        shown = null
    }
}

internal enum class BackgroundEvent {
    STARTED, OFFLINE, RETRY, CORE_LOST, TUN_LOST, REVOKED, STOPPED, SCREEN_STOP,
    REMOVED, DESTROYED, NOTIFY_FAILED, START_FAILED, CHECK_OK, CHECK_FAILED,
    CHECK_DIRECT, CHECK_BLOCKED, RESTORE_SKIPPED, CLEANUP_FAILED,
    SWITCH_WIFI, SWITCH_RECOVERED, SWITCH_FAILED
}

// Короткий след в памяти процесса, общий для службы и нового окна Flutter.
// У записей ровно два поля. Текст исключений и содержимое профиля не принимаются.
internal class BackgroundEvents {
    private val rows = ArrayDeque<Pair<BackgroundEvent, Long>>()

    @Synchronized
    fun record(event: BackgroundEvent, now: Long = System.currentTimeMillis()) {
        // Повторяющийся отказ при обновлении скорости не должен вытеснить
        // собственно причину сбоя. Оставляем время последней неудачи.
        if (event == BackgroundEvent.NOTIFY_FAILED && rows.lastOrNull()?.first == event) {
            rows.removeLast()
        }
        if (rows.size == 16) rows.removeFirst()
        rows.addLast(event to now)
    }

    @Synchronized
    fun recent(now: Long = System.currentTimeMillis()): List<Map<String, Any>> {
        rows.removeAll { (_, time) -> now - time !in 0L..<3_600_000L }
        return rows.asReversed().map { (event, time) ->
            mapOf("event" to event.name, "time" to time)
        }
    }
}
