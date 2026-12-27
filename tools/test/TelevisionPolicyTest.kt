package online.pvpnass.client

fun main() {
    val id = "0123456789abcdef".repeat(2)
    val code = "K7M2XQ4P"
    check(TelevisionPolicy.id(id))
    check(!TelevisionPolicy.id(id.uppercase()))
    check(!TelevisionPolicy.id(id.drop(1)))
    check(!TelevisionPolicy.id(id + "0"))
    check(TelevisionPolicy.code(code))
    for (bad in listOf("abcdefgh", "ABCDEF10", "ABCD0EFG", "ABCDEFGI", "ABCDEFGO",
        "ABCDEFG8\n", "ABCDEFG/", "ABCDEFG", "ABCDEFG89")) {
        check(!TelevisionPolicy.code(bad))
    }

    val link = "https://example.org/sub/example"
    fun allowed(value: String) = TelevisionPolicy.link(value) {
        !it.isAnyLocalAddress && !it.isLoopbackAddress && !it.isSiteLocalAddress
    }
    check(allowed(link))
    check(allowed("https://example.org:8443/path?q=example"))
    check(allowed("https://8.8.8.8/sub"))
    check(allowed("https://[2606:4700:4700::1111]/sub"))
    for (wrong in listOf("http://example.org", "https://localhost/", "https://host.local/a",
        "https://192.168.10.1/sub", "https://127.0.0.1/sub", "https://[::1]/sub",
        "https://[fe80::1%25zone]/", "https://ex@ample.org", "https://@example.org",
        "https://example.org:0/", "https://example.org:70000/", "https://example.org:/",
        "https://example.org:0443/", "$link?fallback-url=example", "$link?fallback%2Durl=value",
        "https://127.1/sub", "https:///example.org", "https://example.org\\@test.org/sub",
        "vless://example.org", "$link#", "$link#key", "$link%00", "$link%5C", "$link%0a",
        "$link\n", "$link x", link + "a".repeat(8192), link + "я".repeat(4100))) {
        check(!allowed(wrong))
    }
    check(allowed(link.padEnd(8192, 'a')))

    val state = mapOf<String, Any?>("phase" to "connected", "node" to 3L,
        "stopEpoch" to 4L, "sessionSeq" to 9L)
    fun route(s: Map<String, Any?> = state, epoch: Long = 4, xray: Boolean = true) =
        TelevisionPolicy.route(s, epoch, 1, xray)
    val live = checkNotNull(route())
    check(route(state + ("seconds" to 99)) == live)
    check(route(xray = false) == null)
    check(route(epoch = 5) == null)
    for (bad in listOf("phase" to "connecting", "phase" to "disconnecting",
        "phase" to "disconnected", "phase" to "error", "error" to "cleanupFailed",
        "error" to "permissionRevoked", "error" to "trafficBlocked", "sessionSeq" to 0L,
        "node" to null, "node" to -1L, "stopEpoch" to -1L)) {
        check(route(state + bad) == null)
    }
    check(TelevisionPolicy.status(204, true) == "accepted")
    check(TelevisionPolicy.status(204, false) == "failed")
    check(TelevisionPolicy.status(409, true) == "used")
    check(TelevisionPolicy.status(413, true) == "invalid")
    for (post in listOf(false, true)) {
        check(TelevisionPolicy.status(404, post) == "expired")
        check(TelevisionPolicy.status(429, post) == "limited")
        check(TelevisionPolicy.status(429, post, true) == "expired")
        for (status in listOf(301, 302, 307, 308, 500, 503)) {
            check(TelevisionPolicy.status(status, post) == (if (post) "unknown" else "failed"))
        }
    }
    for (changed in listOf(null, live.copy(node = 7), live.copy(generation = 2),
        live.copy(session = 10), live.copy(stop = 5))) {
        val permit = TelevisionPermit(live, 0)
        check(permit.ready(1, live))
        check(permit.problem(2, changed) == "changed")
        check(!permit.claim(3, changed))
    }
    val slow = TelevisionPermit(live, 0)
    check(slow.problem(14999, live) == null)
    check(slow.problem(15000, live) == "failed")
    check(!slow.ready(15000, live))
    val stale = TelevisionPermit(live, 0)
    check(!stale.claim(1, live))
    check(stale.ready(2, live))
    check(!stale.ready(3, live))
    check(stale.problem(119999, live) == null)
    check(stale.problem(120000, live) == "expired")
    check(!stale.claim(120000, live))
    val last = TelevisionPermit(live, 0)
    check(last.ready(1, live) && last.claim(119999, live))
    check(!last.dispatch(120000, live))
    val revoked = TelevisionPermit(live, 0)
    check(revoked.ready(1, live) && revoked.claim(2, live))
    check(revoked.close("cancelled") == "cancelled")
    check(!revoked.dispatch(3, live))
    val attempt = TelevisionPermit(live, 0)
    check(attempt.ready(1, live) && attempt.claim(2, live))
    check(!attempt.claim(3, live))
    check(attempt.dispatch(4, live))
    check(!attempt.dispatch(5, live))
    check(attempt.problem(6, null) == "unknown")
    check(attempt.problem(15002, live) == "unknown")
    check(attempt.close("cancelled") == "unknown")
    check(!attempt.claim(7, live))
    val answered = TelevisionPermit(live, 0)
    check(answered.ready(1, live) && answered.claim(2, live) && answered.dispatch(3, live))
    check(answered.close("expired", reply = true) == "expired")
    println("Android TV relay: parameters, public URL, routing, deadline and single-use consent OK")
}
