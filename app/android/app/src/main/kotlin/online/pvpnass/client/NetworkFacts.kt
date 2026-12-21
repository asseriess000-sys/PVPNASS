package online.pvpnass.client

internal enum class LinkKind(val wire: String) {
    UNKNOWN("unknown"), WIFI("wifi"), CELLULAR("cellular"), ETHERNET("ethernet");

    companion object {
        fun classify(wifi: Boolean, cellular: Boolean, ethernet: Boolean): LinkKind = when {
            wifi && !cellular && !ethernet -> WIFI
            cellular && !wifi && !ethernet -> CELLULAR
            ethernet && !wifi && !cellular -> ETHERNET
            else -> UNKNOWN
        }
    }
}

internal data class NetworkFacts(val kind: LinkKind = LinkKind.UNKNOWN, val metered: Boolean? = null)

/** У VPN может быть собственная метка расхода. В этом случае используем
 * сведения только однозначно подходящей физической сети того же типа.
 * Наличие SIM или соседнего Wi-Fi само по себе ничего не говорит о выборе ОС. */
internal class NetworkSelection<K : Any> {
    private var current: K? = null
    private var selected = NetworkFacts()
    private var tunnel = false
    private val physical = mutableMapOf<K, NetworkFacts>()

    fun available(id: K?) {
        if (id == current) return
        current = id
        selected = NetworkFacts()
        tunnel = false
    }

    fun changed(id: K, link: NetworkFacts, vpn: Boolean) {
        if (id != current) return
        selected = link
        tunnel = vpn
    }

    fun lost(id: K) {
        if (id == current) available(null)
    }

    fun candidate(id: K, facts: NetworkFacts?) {
        if (facts == null) physical.remove(id) else physical[id] = facts
    }

    fun snapshot(): NetworkFacts {
        if (selected.kind == LinkKind.UNKNOWN) return NetworkFacts()
        if (!tunnel) return selected
        val source = physical.values.singleOrNull { it.kind == selected.kind }
        return NetworkFacts(selected.kind, source?.metered)
    }
}
