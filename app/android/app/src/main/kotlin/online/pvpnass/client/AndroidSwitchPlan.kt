package online.pvpnass.client

internal data class ReserveNetwork(
    val wifi: Boolean, val cellular: Boolean, val vpn: Boolean,
    val validated: Boolean, val internet: Boolean, val portal: Boolean,
) {
    fun allows(recovering: Boolean) = !vpn && internet && validated && !portal &&
        (recovering || (wifi && !cellular))
}

// Согласие на одну попытку в текущем TUN. На диск не записываем ни цель,
// ни подтверждение. Ноль минут выключает переключение при появлении Wi-Fi.
internal data class SwitchChoice(
    val source: Long,
    val target: Long,
    val epoch: Long,
    val wifiMinutes: Int,
    val recover: Boolean,
    val expires: Long,
    val references: Set<Long>,
) {
    init {
        require(source > 0 && target > 0 && source != target && epoch >= 0)
        require(wifiMinutes in 0..20 && (wifiMinutes != 0 || recover) && expires >= 0)
        require(source in references && target in references && references.all { it > 0 })
    }
}

internal class SessionSwitchPlans<T, N : Any> {
    // Профиль содержит ключи. Исключаем его из toString и ответов Flutter.
    class Ticket<T>(val choice: SwitchChoice, val payload: T)
    @Volatile private var entry: Ticket<T>? = null
    @Volatile var revision = 0L
        private set
    private var observed: N? = null
    private var since = 0L
    val armed get() = entry != null
    val protectedNodes get() = entry?.choice?.references ?: emptySet()

    @Synchronized
    fun describe(): Map<String, Any> = buildMap {
        put("revision", revision)
        entry?.choice?.let {
            put("targetId", it.target)
            put("sourceId", it.source)
            put("wifiMinutes", it.wifiMinutes)
            put("recover", it.recover)
        }
    }

    @Synchronized
    fun arm(choice: SwitchChoice, payload: T, expectedRevision: Long): Boolean {
        if (revision != expectedRevision || armed) return false
        entry = Ticket(choice, payload)
        revision++
        return true
    }

    @Synchronized
    fun clear() {
        entry = null
        paused()
        revision++ // Отзываем и ещё не дошедшее до службы согласие.
    }

    @Synchronized
    fun cancel(expectedRevision: Long): Boolean {
        if (revision != expectedRevision || !armed) return false
        clear()
        return true
    }

    @Synchronized
    fun retain(valid: Set<Long>) {
        if (!valid.containsAll(protectedNodes)) clear()
    }

    @Synchronized
    fun paused() {
        observed = null
        since = 0L
    }

    @Synchronized
    fun interrupted(network: N) {
        if (observed == network) paused()
    }

    @Synchronized
    fun candidate(source: Long, epoch: Long, wifi: N?, elapsed: Long,
                  now: Long, lost: Boolean): Ticket<T>? {
        val ticket = entry ?: return null
        val choice = ticket.choice
        if (choice.source != source || choice.epoch != epoch ||
            (choice.expires != 0L && now >= choice.expires)) {
            clear()
            return null
        }
        if (lost) return ticket.takeIf { choice.recover }
        if (wifi == null || choice.wifiMinutes == 0) {
            paused()
            return null
        }
        if (wifi != observed || elapsed < since) {
            observed = wifi
            since = elapsed
        }
        return ticket.takeIf { elapsed - since >= choice.wifiMinutes * 60_000L }
    }

    @Synchronized
    fun claim(ticket: Ticket<T>): Boolean {
        if (entry !== ticket) return false
        clear()
        return true
    }
}
