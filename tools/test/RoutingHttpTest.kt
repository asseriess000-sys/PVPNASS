package online.pvpnass.client

import okhttp3.CookieJar
import okhttp3.Protocol
import okhttp3.Response
import okhttp3.ResponseBody.Companion.toResponseBody
import java.net.InetAddress
import java.net.Proxy

// Synthetic responses and literal IP bytes only. No sockets or hostname lookup.
fun main() {
    val idle = mapOf("phase" to "disconnected", "stopEpoch" to 3L)
    fun permits(
        state: Map<String, Any?> = idle,
        epoch: Long = 3L,
        alwaysOn: Boolean? = null,
        serviceIdle: Boolean = true,
        visible: Boolean = false,
        background: Boolean = true,
    ) = RoutingHttp.permits(state, epoch, alwaysOn, serviceIdle, visible, background)
    check(permits())
    check(permits(visible = true, background = false))
    check(!permits(visible = true))
    check(!permits(background = false))
    check(!permits(epoch = 4L))
    check(!permits(alwaysOn = true))
    check(!permits(serviceIdle = false))
    check(!permits(idle + ("alwaysOn" to true)))
    check(!permits(idle + ("error" to "permissionDenied")))
    for (phase in listOf("connecting", "connected", "disconnecting", "error", "unknown", null)) {
        check(!permits(idle + ("phase" to phase)))
    }
    val host = "rules.example.org"
    val raw = "https://$host/approved.json"
    val get = RoutingHttp.request(raw, host, false)
    check(get.url.toString() == raw && get.method == "GET")
    check(get.headers.names().map { it.lowercase() }.toSet() ==
        setOf("accept", "accept-encoding", "connection"))
    check(get.header("Accept-Encoding") == "identity")
    check(get.header("Connection") == "close")
    check(runCatching { RoutingHttp.request(raw, "different.example", false) }.isFailure)
    check(runCatching { RoutingHttp.request(raw, host, true) }.isFailure)
    check(RoutingHttp.request("https://$host/list.csv", host, true).method == "GET")
    for (url in listOf(
        "http://$host/r.json", "https://$host:444/r.json", "https://a@$host/r.json",
        "https://$host/a/../r.json", "https://$host/a/%2e%2e/r.json",
        "https://$host/r.json?q=x", "https://$host/r.json#private", "https://$host/a\\r.json",
        "https://$host/.//r.json", "https://$host/other.dat",
    )) check(runCatching { RoutingHttp.request(url, host, false) }.isFailure)
    for (bad in listOf("127.0.0.1", "localhost", "rules.local", "xn--abc.com",
        "internal.home", "vpn.lan", "host.arpa", "a.internal")) {
        check(runCatching { RoutingHttp.request("https://$bad/r.json", bad, false) }.isFailure)
    }

    val client = RoutingHttp.client { true }
    check(client.proxy === Proxy.NO_PROXY && !client.followRedirects && !client.followSslRedirects)
    check(client.cookieJar === CookieJar.NO_COOKIES && !client.retryOnConnectionFailure)
    check(client.callTimeoutMillis == 20_000)
    val good = InetAddress.getByAddress(byteArrayOf(8, 8, 8, 8))
    check(RoutingHttp.destination(listOf(good)) == listOf(good))
    check(runCatching { RoutingHttp.destination(emptyList()) }.isFailure)
    for (bad in listOf(
        byteArrayOf(127,0,0,1), byteArrayOf(10,0,0,1), byteArrayOf(100,67,0,1),
        byteArrayOf(-64,31,-60,1), byteArrayOf(-64,52,-63,3), byteArrayOf(-64,-81,48,1),
        byteArrayOf(-87,-2,0,1), ByteArray(16),
    )) check(runCatching { RoutingHttp.destination(listOf(good, InetAddress.getByAddress(bad))) }.isFailure)

    fun reply(code: Int = 200, type: String = "application/json", size: Int = 2,
              length: Int = size, encoding: String = "identity") =
        Response.Builder().request(get).protocol(Protocol.HTTP_1_1).code(code).message("fixture")
            .header("Location", "https://other.invalid/private")
            .header("Content-Type", type).header("Content-Encoding", encoding)
            .header("Content-Length", length.toString()).body(ByteArray(size).toResponseBody()).build()
    check(RoutingHttp.body(reply(), false) { true }.size == 2)
    for (bad in listOf(reply(code = 301), reply(code = 302), reply(code = 307),
        reply(code = 308), reply(code = 503), reply(type = "text/html"), reply(length = 1),
        reply(length = 3), reply(size = 1024 * 1024 + 1), reply(encoding = "gzip"))) {
        check(runCatching { RoutingHttp.body(bad, false) { true } }.isFailure)
    }
    check(runCatching { RoutingHttp.body(reply(), false) { false } }.isFailure)
    check(runCatching { RoutingHttp.body(reply(type = "text/plain", size = 65537), true) { true } }.isFailure)
    println("Routing HTTPS policy, public destinations, responses and cancellation passed.")
}
