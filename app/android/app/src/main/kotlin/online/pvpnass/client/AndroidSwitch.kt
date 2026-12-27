package online.pvpnass.client

// Даже первое открытие ядра может произойти после ожидания сети. Повторные
// попытки относятся только к восстановлению ранее работавшей сессии.
internal enum class StartFailure { STOPPING, FINISH, HOLD, RETRY }

internal fun failedStart(active: Boolean, tunnel: Boolean, recovering: Boolean,
                         portBusy: Boolean): StartFailure = when {
    !active -> StartFailure.STOPPING
    !tunnel -> StartFailure.FINISH
    !recovering || portBusy -> StartFailure.HOLD
    else -> StartFailure.RETRY
}

// То, что нельзя незаметно изменить под уже установленным Android TUN.
// Учитываем UID после переустановки приложения. Для автоматического MTU
// сохраняем фактическое значение открытого интерфейса, как при смене сети.
internal data class TunnelSettings(
    val mode: String,
    val apps: Map<String, Int>,
    val mtu: Int,
    val automatic: Boolean,
    val metered: Boolean,
    val wake: Boolean,
    val screenStop: Boolean,
    val alwaysOn: Boolean?,
    val lockdown: Boolean?,
    val ports: Map<String, Int>,
    val routes: RoutePlan,
) {
    fun compatible(next: TunnelSettings) =
        copy(routes = next.routes) == next &&
            routes.includes.toSet() == next.routes.includes.toSet() &&
            routes.excludes.toSet() == next.routes.excludes.toSet()

    // Сравниваем именно список, переданный Builder при открытии VPN.
    // В ответе нет имён пакетов, UID, адресов или настроек сервера.
    fun appReport(draft: Map<*, *>, flags: Map<String, Boolean>?): Map<String, Any?>? {
        val choice = draft["mode"] as? String ?: return null
        if (choice != "allow" && choice != "deny" && choice != "all") return null
        val list = draft["packages"] as? List<*> ?: return null
        if (choice == "all" && list.isNotEmpty()) return null
        val names = mutableSetOf<String>()
        for (id in list) if (id !is String || id.isBlank() || !names.add(id)) return null
        return mapOf(
            "mode" to mode, "count" to apps.size,
            "sameSelection" to (choice == mode && names == apps.keys),
            // Системные параметры могли измениться после открытия VPN.
            "alwaysOn" to flags?.get("alwaysOn"), "lockdown" to flags?.get("lockdown"),
        )
    }
}

// Статистику Android обновляет часто. В отличие от eventSeq номер сеанса
// остаётся прежним при обычном изменении счётчиков.
internal fun appSession(state: Map<String, Any?>, node: Long, epoch: Long, busy: Boolean): Long? {
    if (busy || node <= 0L || state["node"] != node || state["stopEpoch"] != epoch ||
        state["phase"] != "connected" || state["error"] != null || state["proxyOnly"] != false) return null
    return (state["sessionSeq"] as? Long)?.takeIf { it > 0L }
}

// Выполняется только в очереди службы. Ни смена цели, ни откат не владеют
// TUN: закрыть его может только остановка службы. После ручной остановки
// очередь сама освободит даже частично запущенное ядро.
internal fun <T> replaceCore(
    previous: T, target: T, restore: Boolean,
    active: () -> Boolean,
    stop: () -> Boolean,
    start: (T) -> Unit,
    block: () -> Unit,
): String? {
    fun hold(clean: Boolean): String {
        if (!active()) return "selectionChanged"
        block()
        return if (clean) "trafficBlocked" else "cleanupFailed"
    }
    if (!active()) return "selectionChanged"
    if (!stop()) return hold(false)
    if (!active()) return "selectionChanged"
    val reason = try {
        start(target)
        return if (active()) null else "selectionChanged"
    } catch (e: Exception) {
        if (e.message == "portUnavailable") "portUnavailable" else "connectionFailed"
    }
    if (!active()) return "selectionChanged"
    // Даже неудачный запуск мог открыть часть портов.
    if (!stop()) return hold(false)
    if (!restore) return hold(true)
    if (!active()) return "selectionChanged"
    try {
        start(previous)
        return if (active()) reason else "selectionChanged"
    } catch (_: Exception) {
        if (!active()) return "selectionChanged"
        return hold(stop())
    }
}
