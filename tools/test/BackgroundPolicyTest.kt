package online.pvpnass.client

// Проверяем решения службы на JVM. Команд Android и доступа к сети нет.
fun main() {
    val vpn = widgetStatus("connected", proxy = false, managed = false)
    check(vpn == WidgetStatus.VPN && vpn.canStop)
    check(canPinWidget(26, true, true, true))
    check(!canPinWidget(25, true, true, true))
    check(!canPinWidget(35, false, true, true))
    check(!canPinWidget(35, true, false, true))
    check(!canPinWidget(35, true, true, false))
    check(vpn.allowWidgetStop(unlocked = true, sameSession = true))
    check(!vpn.allowWidgetStop(unlocked = false, sameSession = true))
    check(!vpn.allowWidgetStop(unlocked = true, sameSession = false))
    check(!WidgetStatus.MANAGED.allowWidgetStop(unlocked = true, sameSession = true))
    val proxy = widgetStatus("connected", proxy = true, managed = false)
    check(proxy == WidgetStatus.PROXY && proxy.canStop)
    check(widgetStatus("connected", proxy = false, managed = true) == WidgetStatus.MANAGED)
    for (phase in listOf("disconnected", "disconnecting", "connecting", "error", null)) {
        check(!widgetStatus(phase, proxy = true, managed = false).canStop)
        check(!widgetStatus(phase, proxy = false, managed = true).canStop)
    }
    check(!WidgetStatus.MANAGED.canStop)
    for (failure in listOf("trafficBlocked", "cleanupFailed")) {
        val blocked = widgetStatus("connecting", proxy = false, managed = false, error = failure)
        check(blocked == WidgetStatus.BLOCKED && blocked.canStop)
        check(!widgetStatus("connecting", proxy = false, managed = true, error = failure).canStop)
        check(!widgetStatus("connecting", proxy = true, managed = false, error = failure).canStop)
        check(!widgetStatus("error", proxy = false, managed = false, error = failure).canStop)
    }
    val remind = WifiReminder()
    // Уведомляем только при переходе мобильной сети на однозначный Wi-Fi.
    // Первый старт, дубликаты событий и смешанный транспорт не подходят.
    fun arrive(mobile: Boolean = false, wifi: Boolean = false, vpn: Boolean = false,
               enabled: Boolean = true, now: Long = 1) = remind.arrive(mobile, wifi, vpn, enabled, now)
    check(!arrive(wifi = true))
    for (disabled in listOf("opt", "vpn", "mixed", "unknown")) {
        check(!arrive(mobile = true))
        check(!arrive(mobile = disabled == "mixed", wifi = disabled != "unknown",
            vpn = disabled == "vpn", enabled = disabled != "opt"))
        check(!arrive(wifi = true))
    }
    check(!arrive(mobile = true))
    check(arrive(wifi = true))
    repeat(1000) { check(!arrive(wifi = true)) }
    check(!arrive(mobile = true))
    check(!arrive(wifi = true, now = 120000))
    check(!arrive(mobile = true))
    check(arrive(wifi = true, now = 120001))
    check(!arrive(mobile = true))
    remind.close()
    check(!arrive(wifi = true, now = 999999))
    // Оба освобождения обязательны даже после ошибки первого. Повторный
    // stop без ресурсов не может опровергнуть предыдущую ошибку драйвера.
    for (coreFails in listOf(true, false)) for (tunFails in listOf(true, false)) {
        val cleanup = SessionCleanup()
        var actions = 0
        val clean = cleanup.release(
            core = { actions++; if (coreFails) error("stop") },
            tunnel = { actions++; if (tunFails) throw java.io.IOException() },
        )
        check(actions == 2 && clean == (!coreFails && !tunFails))
        check(cleanup.failed == !clean)
        check(cleanup.release({}) == clean)
    }
    check(vpnConsent(proxyOnly = false, service = true, tun = true, error = null) == true)
    check(vpnConsent(proxyOnly = false, service = true, tun = false, error = null) == null)
    check(vpnConsent(proxyOnly = false, service = false, tun = true, error = null) == null)
    check(vpnConsent(proxyOnly = false, service = false, tun = null, error = "permissionDenied") == false)
    check(vpnConsent(proxyOnly = false, service = false, tun = null, error = "permissionRevoked") == false)
    check(vpnConsent(proxyOnly = true, service = true, tun = false, error = "permissionRevoked") == null)
    check(InstallPolicy.route("error", "permissionRevoked", idle = true) == InstallPolicy.Route.BLOCKED)
    check(InstallPolicy.route("error", "permissionRevoked", idle = false) == InstallPolicy.Route.BLOCKED)
    check(vpnConsent(proxyOnly = true, service = true, tun = true, error = "permissionDenied") == null)
    check(vpnConsent(proxyOnly = true, service = true, tun = false, error = null) == null)
    val flags = listOf(null, false, true)
    for (app in flags) for (channel in flags) {
        val result = notificationAccess(app, channel)
        when {
            app == false -> check(result == "appBlocked")
            channel == false -> check(result == "channelBlocked")
            app == true && channel == true -> check(result == "allowed")
            else -> check(result == null)
        }
    }
    for (manufacturer in listOf("Xiaomi", "Redmi", "POCO", "xiaomi")) {
        check(isXiaomi(manufacturer, ""))
        check(isXiaomi("", manufacturer))
    }
    check(!isXiaomi("Other", "not-Xiaomi"))
    check(settingsPages("autostart", true, 35, false) ==
        listOf(SettingsPage.XIAOMI_AUTOSTART, SettingsPage.APP))
    check(settingsPages("autostart", false, 35, true) == listOf(SettingsPage.APP))
    check(settingsPages("notifications", true, 24, false) == listOf(SettingsPage.APP))
    check(settingsPages("notifications", false, 35, true) ==
        listOf(SettingsPage.CHANNEL, SettingsPage.NOTIFICATIONS, SettingsPage.APP))
    check(settingsPages("notifications", false, 35, false) ==
        listOf(SettingsPage.NOTIFICATIONS, SettingsPage.APP))
    check(settingsPages("vpn", true, 35, true) == listOf(SettingsPage.VPN, SettingsPage.APP))
    check(settingsPages("battery", true, 35, true).last() == SettingsPage.APP)
    check(settingsPages("battery", false, 35, true) == listOf(SettingsPage.BATTERY, SettingsPage.APP))
    check(settingsPages("anything", true, 35, false).isEmpty())
    check(settingsPages("app", true, 35, false) == listOf(SettingsPage.APP))
    // Возвращаем пропущенное уведомление только после реального
    // разрешения. Обычный возврат в окно и неизвестный ответ не подходят.
    for (denied in listOf("appBlocked", "channelBlocked")) {
        val notifications = NotificationReview()
        check(!notifications.observe("allowed"))
        check(!notifications.observe(denied))
        check(!notifications.observe(null))
        check(!notifications.observe(denied))
        check(notifications.observe("allowed"))
        repeat(1_000) { check(!notifications.observe("allowed")) }
    }

    check(!mayRestore(false, true, 100, null))
    check(!mayRestore(true, false, 100, null))
    check(mayRestore(true, true, 100, null))
    check(mayRestore(true, true, 100, 99))
    check(!mayRestore(true, true, 100, 100))
    check(!mayRestore(true, true, 1, 200))
    check(!mayRestore(true, true, 0, 200))
    val once = requireNotNull(RestartWindow(0, 0).take(100))
    val twice = requireNotNull(once.take(101))
    check(twice.take(102) == null)
    check(twice.take(599_999) == null)
    check(twice.take(600_100)?.count == 1)
    check(twice.take(1) == null)

    check(tileActive("connected"))
    for (phase in listOf(null, "connecting", "disconnecting", "disconnected", "error")) {
        check(!tileActive(phase))
    }
    val events = BackgroundEvents()
    // Только явные коды и время. Нет полей для текста ошибки или адреса.
    repeat(200) { n -> events.record(if (n % 2 == 0) BackgroundEvent.OFFLINE else BackgroundEvent.STARTED, 1_000L + n) }
    val recent = events.recent(1_200)
    check(recent.size == 16)
    check(recent.all { it.keys == setOf("event", "time") })
    check(recent.first() == mapOf("event" to "STARTED", "time" to 1199L))
    check(recent.last()["time"] == 1184L)
    check(events.recent(1_200L + 3_600_000L).isEmpty())
    check(events.recent(1_200).isEmpty())
    events.record(BackgroundEvent.REMOVED, 4100)
    repeat(1000) { events.record(BackgroundEvent.NOTIFY_FAILED, 4200L + it) }
    check(events.recent(5300).map { it["event"] } == listOf("NOTIFY_FAILED", "REMOVED"))
    check(events.recent(5300).first()["time"] == 5199L)
    println("Android background status, settings fallback, silent restart guard and bounded diagnostics OK")
}
