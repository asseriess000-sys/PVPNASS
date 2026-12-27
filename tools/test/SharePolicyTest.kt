package online.pvpnass.client

import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream

fun main() {
    check(SharePolicy.durationMs == 900_000L)
    val data = ByteArray(2 * DEFAULT_BUFFER_SIZE + 1) { it.toByte() }
    val output = ByteArrayOutputStream()
    check(SharePolicy.forward(ByteArrayInputStream(data), output) { true })
    check(output.toByteArray().contentEquals(data))
    output.reset()
    // Чтение второго блока завершилось после глубокого сна, ровно на границе срока.
    var now = SharePolicy.durationMs - 1
    val source = object : ByteArrayInputStream(data) {
        override fun read(buffer: ByteArray, offset: Int, length: Int): Int {
            if (pos > 0) now++
            return super.read(buffer, offset, length)
        }
    }
    check(!SharePolicy.forward(source, output) { now < SharePolicy.durationMs })
    check(output.toByteArray().contentEquals(data.copyOf(DEFAULT_BUFFER_SIZE)))
    output.reset()
    check(!SharePolicy.forward(ByteArrayInputStream(data), output) { false })
    check(output.size() == 0)
    val host = "192.168.10.2"
    check(SharePolicy.allowed(host, 24, "192.168.10.110"))
    check(SharePolicy.allowed("10.0.0.2", 28, "10.0.0.14"))
    check(SharePolicy.allowed("172.31.0.2", 24, "172.31.0.9"))
    for (peer in listOf(host, "", "192.168.10.0", "192.168.10.255", "192.168.11.3",
        "192.168.10.010", "192.168.10.256", "192.168.10.+7", "example.invalid",
        "0.0.0.0", "127.0.0.1", "::1", "192.168.10.7/24", "192.168.10.7 ")) {
        check(!SharePolicy.allowed(host, 24, peer))
    }
    for (prefix in listOf(0, 15, 31, 32, 33)) {
        check(!SharePolicy.allowed(host, prefix, "192.168.10.3"))
    }
    for (prefix in listOf("172.32.0", "172.15.0", "203.0.113", "100.64.0", "169.254.2")) {
        check(!SharePolicy.allowed("$prefix.2", 24, "$prefix.3"))
    }
    val network = PairNetworkPolicy(
        0x7_1234_5678L, LinkKind.WIFI, false, listOf(host to 24),
        setOf("192.168.10.1", "192.168.10.254"), false,
    )
    val request = mapOf("peer" to "192.168.10.3")
    val expected = mapOf("ip" to host, "prefix" to 24, "id" to network.id, "tv" to false)
    check(network.reply(null, network.id) == expected)
    check(network.reply(request, network.id) == expected)
    check(network.copy(kind = LinkKind.ETHERNET, tv = true).reply(request, network.id) ==
        expected + ("tv" to true))
    for (peer in listOf(host, "", "192.168.10.0", "192.168.10.255", "192.168.11.3",
        "192.168.10.010", "192.168.10.1", "192.168.10.254", "example.invalid",
        "0.0.0.0", "127.0.0.1", "::1", "192.168.10.7/24", "192.168.10.7 ")) {
        check(network.reply(mapOf("peer" to peer), network.id) == null)
    }
    for (bad in listOf(request + ("extra" to "value"), mapOf("peer" to 1),
        mapOf("peer" to null), "peer", listOf("192.168.10.3"))) {
        check(network.reply(bad, network.id) == null)
    }
    check(network.reply(request, null) == null)
    check(network.reply(request, network.id + 1) == null)
    for (bad in listOf(
        network.copy(vpn = true),
        network.copy(kind = LinkKind.CELLULAR),
        network.copy(kind = LinkKind.UNKNOWN),
        network.copy(hosts = emptyList()),
        network.copy(hosts = listOf(host to 24, "10.0.0.2" to 16)),
        network.copy(hosts = listOf("192.168.10.1" to 24)),
        network.copy(hosts = listOf("192.168.10.0" to 24)),
        network.copy(hosts = listOf("192.168.10.255" to 24)),
        network.copy(hosts = listOf("192.168.10.2" to 15)),
        network.copy(hosts = listOf("198.51.100.10" to 24)),
        network.copy(hosts = listOf("10.0.0.1" to 7)),
        network.copy(hosts = listOf("10.0.0.1" to 31)),
    )) {
        check(bad.reply(null, bad.id) == null)
        check(bad.reply(request, bad.id) == null)
    }
    for ((ip, prefix) in listOf("10.0.0.2" to 8, "172.16.0.2" to 12, "192.168.3.2" to 30)) {
        val local = network.copy(hosts = listOf(ip to prefix))
        check(local.reply(mapOf("peer" to ip.dropLast(1) + "1"), local.id) != null)
    }
    println("Wi-Fi peer and private network pairing policy OK")
}
