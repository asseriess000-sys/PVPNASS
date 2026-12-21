package online.pvpnass.client

import java.net.InetAddress

// Строго числовой разбор. Даже опечатка не должна превращать строку
// из редактора маршрутов в системный запрос DNS при старте VPN.
internal data class RoutePrefix(val address: InetAddress, val bits: Int) {
    val size get() = address.address.size * 8

    fun contains(other: RoutePrefix): Boolean {
        if (bits > other.bits || size != other.size) return false
        val left = address.address
        val right = other.address.address
        for (i in 0 until (bits + 7) / 8) {
            val mask = 255 shl (8 - minOf(8, bits - 8 * i))
            if ((left[i].toInt() xor right[i].toInt()) and mask != 0) return false
        }
        return true
    }

    fun children(): Pair<RoutePrefix, RoutePrefix> {
        val right = address.address
        val i = bits / 8
        right[i] = (right[i].toInt() or (128 shr (bits % 8))).toByte()
        return RoutePrefix(address, bits + 1) to RoutePrefix(InetAddress.getByAddress(right), bits + 1)
    }

    companion object {
        private val hex = Regex("[0-9a-fA-F]{1,4}")

        private fun v6(raw: String): ByteArray {
            val halves = raw.split("::")
            require(halves.size in 1..2)
            fun parse(part: String): List<Int> = if (part.isEmpty()) emptyList()
                else part.split(':').map {
                    require(hex.matches(it))
                    it.toInt(16)
                }
            val head = parse(halves.first())
            val tail = if (halves.size == 2) parse(halves.last()) else emptyList()
            val missing = 8 - head.size - tail.size
            require(if (halves.size == 2) missing > 0 else missing == 0)
            val groups = head + List(missing) { 0 } + tail
            return ByteArray(16) {
                (groups[it / 2] shr (if (it % 2 == 0) 8 else 0)).toByte()
            }
        }

        fun parse(value: String): RoutePrefix {
            require(value.length in 3..43)
            val raw = value.substringBefore('/')
            val bytes = if (':' in raw) v6(raw) else {
                val parts = raw.split('.')
                require(parts.size == 4)
                ByteArray(4) { i ->
                    val n = parts[i].toInt()
                    require(n in 0..255 && n.toString() == parts[i])
                    n.toByte()
                }
            }
            val max = bytes.size * 8
            val mask = value.substringAfter('/', max.toString())
            val bits = mask.toInt()
            require(bits in 8..max && bits.toString() == mask)
            val first = bytes[0].toInt() and 255
            require(first != 0 && if (max == 32) first != 127 && first < 224 else first != 255)
            // Не расширяем молча один адрес до всей сети.
            for (i in bits until max) require(bytes[i / 8].toInt() and (128 shr (i % 8)) == 0)
            return RoutePrefix(InetAddress.getByAddress(bytes), bits)
        }
    }
}

internal data class RoutePlan(val includes: List<RoutePrefix>, val excludes: List<RoutePrefix>) {
    companion object {
        private val all = listOf(4, 16).map { RoutePrefix(InetAddress.getByAddress(ByteArray(it)), 0) }
        private val local = listOf("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16",
            "fc00::/8", "fd00::/8").map(RoutePrefix::parse)
        private val tunnel = listOf("172.19.0.0/30", "fdfe:dcba:9876::/126").map(RoutePrefix::parse)

        fun build(raw: List<String>, excludeLan: Boolean, sdk: Int, locked: Boolean): RoutePlan {
            require(raw.size <= 32)
            val custom = raw.map(RoutePrefix::parse)
            require(custom.none { r -> tunnel.any { it.contains(r) } })
            if (locked || sdk < 29 || (!excludeLan && custom.isEmpty())) return RoutePlan(all, emptyList())
            // fc00::/7 в готовом пресете охватывает fc00::/8 и fd00::/8.
            val preset = if (!excludeLan) emptyList() else local
            val exclusions = (custom + preset).distinct().sortedBy { it.bits }
                .fold(mutableListOf<RoutePrefix>()) { list, item ->
                    if (list.none { it.contains(item) }) list.add(item)
                    list
                }
            // На Android 13+ более точное правило возвращает в VPN
            // адрес DNS и адреса TUN даже при исключении всех частных сетей.
            val keep = tunnel.filter { subnet -> exclusions.any { it.contains(subnet) } }
            if (sdk >= 33) return RoutePlan(all + keep, exclusions)

            // Android 10–12 не умеет excludeRoute. Добавляем в VPN разность
            // множеств, разбивая только те ветки, где есть исключения.
            val result = mutableListOf<RoutePrefix>()
            fun include(item: RoutePrefix) {
                if (keep.any { it.contains(item) } || exclusions.none { item.contains(it) || it.contains(item) }) {
                    if (!item.address.isLoopbackAddress) result.add(item)
                    require(result.size <= 768)
                    return
                }
                if (exclusions.any { it.contains(item) } && keep.none { item.contains(it) }) return
                val (left, right) = item.children()
                include(left)
                include(right)
            }
            all.forEach(::include)
            return RoutePlan(result, emptyList())
        }
    }
}
