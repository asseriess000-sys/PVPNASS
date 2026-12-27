package online.pvpnass.client

/** Одна очередь для всех подписок. Одновременные сроки дают одно
 * напоминание. Названия, ключи и адреса подписок здесь не используются. */
internal data class ExpiryPolicy(
    val dates: Set<Long>,
    val notified: Set<Long>,
    val language: String,
) {
    companion object {
        const val WINDOW_MS = 72L * 3_600_000L
        const val MAX_DATES = 4096

        fun read(raw: Any?, previous: Set<Long>, now: Long): ExpiryPolicy? {
            val data = raw as? Map<*, *> ?: return null
            if (data.keys != setOf("dates", "language")) return null
            val language = data["language"] as? String ?: return null
            if (language != "ru" && language != "en") return null
            val dates = data["dates"] as? List<*> ?: return null
            if (dates.size > MAX_DATES) return null
            val future = sortedSetOf<Long>()
            for (value in dates) {
                val time = value as? Long ?: return null
                if (time <= 0 || time > 8_640_000_000_000_000L) return null
                if (time > now) future.add(time)
            }
            return ExpiryPolicy(future, previous.intersect(future), language)
        }
    }

    private fun waiting(now: Long) = dates.asSequence().filter { it > now && it !in notified }

    fun due(now: Long): Set<Long> = waiting(now).filter { it - now <= WINDOW_MS }.toSet()

    fun next(now: Long, includeDue: Boolean): Long? = waiting(now)
        .map { it - WINDOW_MS }
        .filter { includeDue || it > now }
        .minOrNull()

    fun delivered(now: Long): ExpiryPolicy = copy(notified = notified + due(now))
}
