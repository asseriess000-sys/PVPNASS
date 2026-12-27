package online.pvpnass.client

import okhttp3.Authenticator
import okhttp3.Call
import okhttp3.CookieJar
import okhttp3.Dns
import okhttp3.OkHttpClient
import okhttp3.Protocol
import okhttp3.Request
import okhttp3.Response
import okhttp3.ResponseBody
import okhttp3.ResponseBody.Companion.asResponseBody
import okhttp3.ResponseBody.Companion.toResponseBody
import okio.Buffer
import java.io.IOException
import java.net.InetAddress
import java.net.Proxy
import java.net.SocketTimeoutException
import java.net.UnknownHostException
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import javax.net.ssl.SSLHandshakeException
import kotlin.concurrent.thread

// No server or sockets. Only a synthetic Call can execute in these tests.
private val base = SubscriptionHttp.client()
private val input = mapOf(
    "url" to "https://panel.invalid/fixture?mode=1",
    "scheme" to "https",
    "host" to "panel.invalid",
    "port" to 443,
    "maxBytes" to 4,
    "connectMs" to 5000,
    "receiveMs" to 60000,
    "headers" to mapOf("accept" to "*/*", "x-hwid" to "fixture", "user-agent" to "App"),
)

private inline fun <reified E : Exception> rejects(block: () -> Unit) {
    val error = runCatching { block() }.exceptionOrNull()
    check(error is E) { "Expected ${E::class.simpleName}, got ${error?.javaClass?.simpleName}" }
}

private fun synthetic(body: ResponseBody, status: Int = 200) = Call.Factory { request ->
    object : Call by base.newCall(request) {
        override fun execute(): Response = Response.Builder().request(request)
            .protocol(Protocol.HTTP_1_1).code(status).message("fixture")
            .header("X-Hwid-Limit", "true")
            .header("Authorization", "private")
            .header("X-Internal", "private")
            .header("Set-Cookie", "fixture")
            .header("Set-Cookie2", "fixture")
            .header("Content-Length", "1")
            .header("Location", "https://other.invalid/")
            .body(body).build()
    }
}

private fun checkPolicy() {
    val standard = SubscriptionHttp.client(compatibility = false)
    check(standard.protocols.containsAll(listOf(Protocol.HTTP_2, Protocol.HTTP_1_1)))
    check(standard.proxy === Proxy.NO_PROXY && !standard.followRedirects && !standard.retryOnConnectionFailure)
    check(base.proxy === Proxy.NO_PROXY)
    check(base.cookieJar === CookieJar.NO_COOKIES)
    check(base.proxyAuthenticator === Authenticator.NONE && base.authenticator === Authenticator.NONE)
    check(base.protocols == listOf(Protocol.HTTP_1_1))
    check(!base.followRedirects && !base.followSslRedirects && !base.retryOnConnectionFailure)
    check(base.interceptors.isEmpty() && base.cache == null)
    check(base.hostnameVerifier === OkHttpClient().hostnameVerifier)
    val client = SubscriptionHttp.withTimeouts(base, input)
    check(client.connectTimeoutMillis == 5000 && client.readTimeoutMillis == 60000)
    check(client.callTimeoutMillis == 65000)
    check(client.writeTimeoutMillis == 60000)
    check(client.connectionPool === base.connectionPool)
    check(SubscriptionHttp.client().connectionPool !== base.connectionPool)
    val request = SubscriptionHttp.request(input)
    check(request.method == "GET" && request.body == null && request.header("X-Hwid") == "fixture")
    check(request.header("Cookie") == null)
    check(SubscriptionHttp.request(input + mapOf(
        "headers" to mapOf("if-none-match" to "W/\"demo\"")
    )).header("If-None-Match") == "W/\"demo\"")
    check(SubscriptionHttp.request(input + mapOf(
        "url" to "https://[2001:db8::1]:9443/nodes",
        "host" to "2001:db8::1", "port" to 9443)).url.port == 9443)
    listOf(
        "url" to "https://panel.invalid#local",
        "url" to "https://user@panel.invalid/",
        "url" to "https://@panel.invalid/",
        "url" to "https://other.invalid/",
        "url" to "https://panel.invalid\\@other.invalid/",
        "url" to "https://panel.invalid/\n",
        "url" to "file:///local",
        "scheme" to "http", "port" to 444,
        "headers" to mapOf("cookie" to "fixture"),
        "headers" to mapOf("if-none-match" to "*"),
        "headers" to mapOf("if-none-match" to "\"first\", \"second\""),
        "headers" to mapOf("if-none-match" to "\"demo\"\r\nCookie: no"),
        "headers" to mapOf("accept" to "ok\r\nCookie: no"),
        "headers" to mapOf("authorization" to "fixture"),
        "headers" to mapOf("host" to "other.invalid"),
        "headers" to mapOf("X-Hwid" to "first", "x-hwid" to "second"),
        "headers" to mapOf("accept" to "text/html"),
        "headers" to mapOf("user-agent" to "x".repeat(257)),
    ).forEach { bad ->
        rejects<IllegalArgumentException> { SubscriptionHttp.request(input + bad) }
    }
    for (key in listOf("connectMs", "receiveMs")) {
        for (limit in listOf(-1, 0, 60001)) {
            rejects<IllegalArgumentException> {
                SubscriptionHttp.withTimeouts(base, input + (key to limit))
            }
        }
    }
}

private fun checkRoutes() {
    val panel = SubscriptionOrigin("https", "panel.invalid", 443)
    val loop = SubscriptionOrigin("http", "127.0.0.1", 38681)
    check(loop.literalLoopback && SubscriptionOrigin("http", "::1", 80).literalLoopback)
    for (name in listOf("localhost", "localhost.", "127.1", "127.001.2.3", "127.0.0.1.",
        "127.0.0.1.example.org", "2130706433", "0x7f000001", "::ffff:127.0.0.1")) {
        check(!SubscriptionOrigin("http", name, 80).literalLoopback)
    }
    val xray = panel.select("connected", tunnel = true, idle = false)
    val platform = panel.select("disconnected", tunnel = false, idle = true)
    val local = loop.select("connected", tunnel = true, idle = false)
    check(xray == SubscriptionPath.XRAY && platform == SubscriptionPath.DIRECT)
    check(local == SubscriptionPath.LOOPBACK)
    check(local.permitsResponse(200) && local.permitsResponse(304))
    for (status in listOf(301, 302, 303, 307, 308)) check(!local.permitsResponse(status))
    check(loop.select("disconnected", tunnel = false, idle = true) == SubscriptionPath.LOOPBACK)
    check(loop.copy(host = "::1").select("disconnected", tunnel = false, idle = true) ==
        SubscriptionPath.LOOPBACK)
    for (host in listOf("localhost", "127.1", "127.0.0.2", "127.0.0.1.", "panel.invalid",
        "192.168.10.1", "10.0.0.1", "::ffff:127.0.0.1")) {
        check(loop.copy(host = host).select("disconnected", tunnel = false, idle = true) == null)
    }
    for (state in listOf("connecting", "disconnecting", "error", "reconnecting", "unknown", null)) {
        check(panel.select(state, tunnel = false, idle = true) == null)
        check(loop.select(state, tunnel = true, idle = false) == null)
    }
    check(panel.select("disconnected", tunnel = false, idle = false) == null)
    check(panel.select("error", tunnel = false, idle = true, error = "permissionDenied") ==
        SubscriptionPath.DIRECT)
    check(panel.select("error", tunnel = false, idle = false, error = "permissionDenied") == null)
    for (failure in listOf("permissionRevoked", "cleanupFailed", "networkLost", "stopped")) {
        check(panel.select("error", tunnel = false, idle = true, error = failure) == null)
        check(panel.select("disconnected", tunnel = false, idle = true, error = failure) == null)
    }
    check(panel.select("connected", tunnel = true, idle = false, background = true) == null)
    check(SubscriptionOrigin("http", "fixture.invalid", 80)
        .select("connected", tunnel = true, idle = false) == null)
    val backup = SubscriptionOrigin("https", "backup.invalid", 443)
    val basic = mapOf("user-agent" to "PVPNASS/1 (Android)", "accept" to "*/*")
    check(panel.permits(xray, panel, false, basic + ("x-hwid" to "fixture")))
    check(!panel.permits(xray, backup, true, basic))
    check(panel.permits(platform, backup, true, basic))
    check(!panel.permits(platform, backup, true, basic + ("if-none-match" to "\"cache\"")))
    check(!panel.permits(platform, backup, true, basic + ("x-hwid" to "fixture")))
    check(!panel.permits(platform, backup, true, basic + ("user-agent" to "custom")))
    check(!panel.permits(platform, loop, false, basic))
    check(!loop.permits(local, backup, false, basic))
    check(!loop.permits(local, loop.copy(port = 8080), false, basic))
    check(loop.permits(local, loop, false, basic))
    for (address in listOf(byteArrayOf(127,0,0,1), byteArrayOf(10,0,0,1),
        byteArrayOf(100,64,0,1), byteArrayOf(169.toByte(),254.toByte(),1,1),
        byteArrayOf(192.toByte(),0,2,1), ByteArray(16).apply { this[15] = 1 },
        ByteArray(16).apply { this[0] = 0xfc.toByte() })) {
        check(!SubscriptionHttp.publicIp(InetAddress.getByAddress(address)))
    }
    check(SubscriptionHttp.publicIp(InetAddress.getByAddress(byteArrayOf(8,8,8,8))))
    var valid = false
    var count = 0
    val fixture = base.newBuilder().dns(object : Dns {
        override fun lookup(hostname: String): List<InetAddress> {
            count++
            valid = false
            return listOf(InetAddress.getByAddress(byteArrayOf(8,8,8,8)))
        }
    }).build()
    val guarded = SubscriptionHttp.guardDns(fixture) { valid }
    rejects<IOException> { guarded.dns.lookup("fixture.invalid") }
    check(count == 0)
    valid = true
    rejects<IOException> { guarded.dns.lookup("fixture.invalid") }
    check(count == 1)
}

private fun checkResponses() {
    val request = SubscriptionHttp.request(input)
    fun wire(body: ResponseBody) = Response.Builder().request(request)
        .protocol(Protocol.HTTP_1_1).code(200).message("fixture").body(body).build()
    rejects<SubscriptionHttp.TooLarge> {
        SubscriptionHttp.limitWireBody(wire("12345".toResponseBody()), 4)
    }
    val chunks = Buffer().writeUtf8("12345").asResponseBody()
    SubscriptionHttp.limitWireBody(wire(chunks), 4).use {
        rejects<SubscriptionHttp.TooLarge> { it.body!!.bytes() }
    }
    SubscriptionHttp.limitWireBody(wire("1234".toResponseBody()), 4).use {
        check(it.body!!.string() == "1234")
    }
    for (code in listOf(200, 302, 404)) {
        val exchange = SubscriptionExchange()
        val reply = exchange.start(synthetic("text".toResponseBody(), code), input)
        val headers = reply["headers"] as Map<*, *>
        check(reply["status"] == code)
        check(headers["x-hwid-limit"] == listOf("true"))
        check(headers["location"] == listOf("https://other.invalid/"))
        check(headers.keys.none { it.toString().startsWith("set-cookie", ignoreCase = true) })
        check(headers.keys.none { it == "authorization" || it == "x-internal" })
        if (code == 200) {
            check(!exchange.finished && headers["content-length"] == listOf("4"))
            check(exchange.read()!!.decodeToString() == "text")
            check(exchange.read() == null)
        } else {
            check(headers["content-length"] == null)
        }
        check(exchange.finished)
    }
    val exchange = SubscriptionExchange()
    rejects<SubscriptionHttp.TooLarge> {
        exchange.start(synthetic("excess".toResponseBody()), input)
    }
    exchange.close()
    val unknown = Buffer().writeUtf8("excess").asResponseBody()
    check("content-length" !in (exchange.start(synthetic(unknown), input)["headers"] as Map<*, *>))
    rejects<SubscriptionHttp.TooLarge> { exchange.read() }
    exchange.close()
    for (limit in listOf(-1, 0, SubscriptionHttp.MAX_BYTES + 1)) {
        rejects<IllegalArgumentException> {
            exchange.start(synthetic("".toResponseBody()), input + ("maxBytes" to limit))
        }
    }
    // Unknown size stands in for an already decompressed response. Read a
    // complete 10 MiB without assembling the result body in the test.
    for (extra in 0..1) {
        val body = Buffer()
        repeat(SubscriptionHttp.MAX_BYTES / 8192) { body.write(ByteArray(8192)) }
        if (extra != 0) body.writeByte(0)
        exchange.start(synthetic(body.asResponseBody()), input + ("maxBytes" to SubscriptionHttp.MAX_BYTES))
        var total = 0
        while (total < SubscriptionHttp.MAX_BYTES) {
            val n = checkNotNull(exchange.read()).size
            check(n in 1..65536)
            total += n
        }
        check(total == SubscriptionHttp.MAX_BYTES)
        if (extra == 0) check(exchange.read() == null)
        else rejects<SubscriptionHttp.TooLarge> { exchange.read() }
        exchange.close()
    }
}

private fun checkCancellation() {
    val request = SubscriptionExchange()
    val ready = CountDownLatch(1)
    val aborted = CountDownLatch(1)
    val factory = Call.Factory { source: Request ->
        object : Call by base.newCall(source) {
            override fun execute(): Response {
                ready.countDown()
                check(aborted.await(3, TimeUnit.SECONDS))
                throw IOException()
            }
            override fun cancel() = aborted.countDown()
        }
    }
    var stopped = false
    val worker = thread {
        try {
            request.start(factory, input)
        } catch (_: IOException) {
            stopped = request.stopped
        } finally {
            request.close()
        }
    }
    check(ready.await(3, TimeUnit.SECONDS))
    request.cancel()
    worker.join(3000)
    check(!worker.isAlive && stopped && request.finished)
    val reading = SubscriptionExchange()
    reading.start(synthetic("ok".toResponseBody()), input)
    reading.cancel()
    rejects<IllegalStateException> { reading.read() }
    reading.close()
    check(SubscriptionHttp.failure(SocketTimeoutException("fixture")) == "timeout")
    check(SubscriptionHttp.failure(SSLHandshakeException("fixture")) == "tlsError")
    check(SubscriptionHttp.failure(UnknownHostException("fixture")) == "dnsFailure")
    check(SubscriptionHttp.failure(IOException("fixture")) == "noConnection")
}

fun main() {
    checkPolicy()
    checkRoutes()
    checkResponses()
    checkCancellation()
    println("OkHttp subscription policy, streaming and cancellation passed.")
}
