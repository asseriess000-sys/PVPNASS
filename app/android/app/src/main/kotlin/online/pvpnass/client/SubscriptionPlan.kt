package online.pvpnass.client

/** В системном планировщике только ближайший срок и требование к сети. */
internal data class SubscriptionPlan(val due: Long, val unmetered: Boolean) {
    companion object {
        const val RETRY_MS = 30 * 60 * 1000L
        private const val MAX_MS = 31 * 24 * 60 * 60 * 1000L

        fun read(value: Any?): SubscriptionPlan? {
            val map = value as? Map<*, *> ?: return null
            val date = when (val item = map["due"]) {
                is Long -> item
                is Int -> item.toLong()
                else -> return null
            }
            if (date < 0 || map.size != 2) return null
            return SubscriptionPlan(date, map["unmetered"] as? Boolean ?: return null)
        }

        fun permits(phase: Any?, error: Any?, pending: Boolean): Boolean =
            !pending && (phase == "disconnected" && error == null ||
                    phase == "error" && error == "permissionDenied")

        fun canReplace(changed: Set<Long>, active: Set<Long>, connected: Boolean,
                       idle: Boolean, busy: Boolean): Boolean {
            if (busy || changed.isEmpty() || changed.any { it <= 0 }) return false
            if (idle) return !connected && active.isEmpty()
            return connected && active.isNotEmpty() &&
                active.all { it > 0 && it !in changed }
        }

        fun stale(changed: Set<Long>, primary: Long, selectors: Set<String>): Boolean =
            changed.isEmpty() || primary in changed ||
                selectors.any { it.toLongOrNull() in changed }
    }

    // Дату при каждой загрузке ещё раз сверяет Dart. Если она уже наступила
    // при открытом окне, не будим второй раз приложение в ту же минуту.
    fun delay(now: Long) =
        if (due <= now) RETRY_MS else (due - now).coerceIn(1000L, MAX_MS)

    fun same(other: SubscriptionPlan, now: Long) =
        unmetered == other.unmetered &&
            (due == other.due || (due in 1..now && other.due in 1..now))

    // ОС могла не принять замену расписания. Устаревший запуск обязан
    // учитывать и более строгое ограничение из действующих настроек.
    fun networkPermitted(requireUnmetered: Boolean, metered: Boolean) =
        !metered || !(unmetered || requireUnmetered)
}
