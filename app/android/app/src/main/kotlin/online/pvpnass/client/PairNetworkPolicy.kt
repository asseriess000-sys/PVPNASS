package online.pvpnass.client

/** У пары один однозначный адрес на текущем локальном подключении.
 * Уточнение адреса второго устройства никогда не вызывает DNS. */
internal data class PairNetworkPolicy(
    val id: Long,
    val kind: LinkKind,
    val vpn: Boolean,
    val hosts: List<Pair<String, Int>>,
    val gateways: Set<String>,
    val tv: Boolean,
) {
    fun reply(args: Any?, current: Long?): Map<String, Any>? {
        if (vpn || id == 0L || current != id || kind != LinkKind.WIFI && kind != LinkKind.ETHERNET) {
            return null
        }
        val (ip, prefix) = hosts.singleOrNull() ?: return null
        if (ip in gateways || !SharePolicy.usableHost(ip, prefix)) return null
        if (args != null) {
            if (args !is Map<*, *> || args.size != 1) return null
            val peer = args["peer"] as? String ?: return null
            if (peer.length !in 7..15 || peer in gateways || !SharePolicy.allowed(ip, prefix, peer)) {
                return null
            }
        }
        return mapOf("ip" to ip, "prefix" to prefix, "tv" to tv, "id" to id)
    }
}
