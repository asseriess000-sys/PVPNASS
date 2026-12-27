package online.pvpnass.client

fun main() {
    val socks = mapOf("socksPort" to 10808, "user" to "first", "password" to "!".repeat(12))
    val http = mapOf("httpPort" to 10809, "httpUser" to "second", "httpPassword" to "~".repeat(96))
    val both = socks + http
    for (ports in listOf(socks, http, both)) {
        check(SharePolicy.authenticated(ports + ("session" to 1L)))
        for (key in ports.keys) check(!SharePolicy.authenticated(ports - key))
    }
    check(!SharePolicy.authenticated(emptyMap()))
    for (bad in listOf(
        "httpPort" to 10808, "socksPort" to 10809, "httpPort" to 80, "socksPort" to 0,
        "httpPort" to 65536, "httpPort" to "10809", "user" to "bad:user", "httpUser" to "",
        "password" to "short", "httpPassword" to "x".repeat(97), "password" to " ".repeat(12)
    )) {
        check(!SharePolicy.authenticated(both + bad))
    }
    println("Authenticated proxy ports OK")
}
