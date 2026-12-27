package online.pvpnass.client

// Проверка не принимает произвольный профиль, тег входа и параметры HTTP.
// Адрес проверяет та же политика Go, что используется при обычных замерах.
internal data class ActiveCheckRequest(
    val node: Long, val service: String, val timeout: Int,
    private val epoch: Long, private val proxyOnly: Boolean, private val session: Long?
) {
    fun matches(state: Map<String, Any?>): Boolean =
        state["phase"] == "connected" && number(state["node"]) == node &&
            number(state["stopEpoch"]) == epoch && (state["proxyOnly"] == true) == proxyOnly &&
            number(state["sessionSeq"]) == session

    companion object {
        // Остальные отрицательные коды возвращает active_check.go.
        const val FAILED = -1L
        const val INACTIVE = -5L
        const val INVALID = -6L

        private fun number(value: Any?): Long? = when (value) {
            is Int -> value.toLong()
            is Long -> value
            else -> null
        }

        fun rejection(args: Any?, state: Map<String, Any?>): Long {
            val id = number((args as? Map<*, *>)?.get("node")) ?: return INVALID
            return if (state["phase"] != "connected" || number(state["node"]) != id ||
                number(state["stopEpoch"]) == null) INACTIVE else INVALID
        }

        fun parse(args: Any?, state: Map<String, Any?>): ActiveCheckRequest? {
            val map = args as? Map<*, *> ?: return null
            if (map.size != 3) return null
            val node = number(map["node"]) ?: return null
            val timeout = number(map["timeout"]) ?: return null
            val service = map["service"] as? String ?: return null
            val epoch = number(state["stopEpoch"]) ?: return null
            if (node <= 0 || timeout !in 1L..20L || service.length > 512) return null
            return ActiveCheckRequest(node, service, timeout.toInt(), epoch, state["proxyOnly"] == true,
                number(state["sessionSeq"]))
                .takeIf { it.matches(state) }
        }
    }
}
