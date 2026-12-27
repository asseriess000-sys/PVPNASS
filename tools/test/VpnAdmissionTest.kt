package online.pvpnass.client

fun main() {
    fun allowed(default: Int?, visible: List<Int>, changed: Int? = default): Boolean {
        var read = 0
        return VpnAdmissionPolicy.canStart(
            active = { if (++read == 1) default else changed },
            visible = { visible },
            vpn = {
                when (it) {
                    1 -> false // Wi-Fi
                    2 -> false // сотовая сеть
                    3 -> true  // VPN
                    else -> null
                }
            },
        )
    }

    check(allowed(null, emptyList()))
    check(allowed(1, listOf(1, 2)))
    check(allowed(1, listOf(1, 2), 2))
    check(!allowed(3, listOf(1, 2)))
    check(!allowed(1, listOf(1, 3)))
    check(!allowed(null, listOf(3)))
    check(!allowed(1, listOf(1), 3))
    check(!allowed(4, listOf(1)))
    check(!allowed(2, listOf(1, 4)))
    check(!VpnAdmissionPolicy.canStart({ 1 }, { throw SecurityException() }, { false }))
    check(!VpnAdmissionPolicy.canStart({ 1 }, { listOf(2) }, { throw IllegalStateException() }))
    println("VPN admission passed")
}
