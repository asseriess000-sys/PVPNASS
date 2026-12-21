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
    private var renewAt = 0L
    private var closed = false

    enum class Action { KEEP, ACQUIRE, RELEASE }

    fun update(running: Boolean, held: Boolean, now: Long): Action {
        if (!awake || closed || !running) {
            renewAt = 0L
            return if (held) Action.RELEASE else Action.KEEP
        }
        if (held && now < renewAt) return Action.KEEP
        renewAt = now + RENEW_AFTER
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
        const val RENEW_AFTER = 480_000L
    }
}
