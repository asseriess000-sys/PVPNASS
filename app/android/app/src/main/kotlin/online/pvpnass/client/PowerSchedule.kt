package online.pvpnass.client

// Только подтверждённый системный Always-on меняет назначение органов
// управления Android. Ручная смена профиля из приложения остаётся возможной.
internal fun useVpnSettings(alwaysOn: Boolean?, proxyOnly: Boolean, systemControl: Boolean) =
    systemControl && !proxyOnly && alwaysOn == true

// Внутренние команды Flutter и плитка не содержат номера уведомления.
internal fun currentNotification(expected: Int, received: Int?): Boolean =
    received == null || expected != 0 && received == expected

// Состояние только текущего VPN. После close старый отсчёт или событие
// блокировки не может ни удержать процессор, ни погасить следующий сеанс.
internal class PowerSchedule(val awake: Boolean, stopOnLock: Boolean, sdk: Int) {
    init { require(!awake || !stopOnLock) }
    val listen = stopOnLock && sdk >= 29
    private var deadline: Long? = null
    private var requested = false
    private var closed = false

    enum class Action { KEEP, ACQUIRE, RELEASE }

    // Один срок на сеанс. Потеря сети и перезапуск Xray его не продлевают.
    fun remaining(now: Long) = ((deadline ?: now) - now).coerceIn(0L, TIMEOUT)

    fun update(running: Boolean, held: Boolean, now: Long): Action {
        if (!awake || closed || !running) {
            requested = false
            return if (held) Action.RELEASE else Action.KEEP
        }
        if (deadline == null) deadline = now + TIMEOUT
        if (remaining(now) == 0L) return if (held) Action.RELEASE else Action.KEEP
        if (requested || held) return Action.KEEP
        requested = true
        return Action.ACQUIRE
    }

    fun shouldStop(interactive: () -> Boolean, locked: () -> Boolean,
                   alwaysOn: () -> Boolean, lockdown: () -> Boolean) =
        listen && !closed && runCatching {
            !interactive() && locked() && !alwaysOn() && !lockdown()
        }.getOrDefault(false)

    fun close() { closed = true }

    companion object {
        const val TIMEOUT = 600_000L
    }
}
