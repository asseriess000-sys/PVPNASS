package online.pvpnass.client

fun main() {
    val key = ReserveProof(1, 21, 22, 3, 5, 7)
    val request = ReserveCheckRequest(key, "google", 5)
    val args = mapOf("id" to 1L, "source" to 21, "target" to 22L, "session" to 3,
        "epoch" to 5, "revision" to 7, "service" to "google", "timeout" to 5, "confirmed" to true)
    check(ReserveCheckRequest.parse(args) == request)
    for (bad in listOf(args - "confirmed", args + ("confirmed" to false),
        args + ("service" to "https://example.invalid"), args + ("target" to 21),
        args + ("timeout" to 21), args + ("header" to "ignored"))) {
        check(ReserveCheckRequest.parse(bad) == null)
    }
    val initial = ReserveFrame(21, 3, 5, 7, 11, 12, 13, 400, 900)
    val progress = initial.copy(sent = 440)
    fun trial() = ReserveTrial(request, initial, 0)
    fun stalled(): ReserveTrial {
        val t = trial()
        check(t.observe(initial.copy(sent = 410), 1000) == CheckStage.WAIT)
        check(t.observe(progress, 2000) == CheckStage.WAIT)
        check(t.observe(progress, 8999) == CheckStage.WAIT)
        check(t.observe(progress, 9000) == CheckStage.PROBE)
        check(t.service == "google")
        return t
    }
    check(trial().observe(initial, 12000) == CheckStage.NO_TRAFFIC)
    check(trial().observe(initial.copy(sent = 800), 12000) == CheckStage.NO_TRAFFIC)
    check(trial().observe(initial.copy(received = 901), 1000) == CheckStage.REPLY)
    check(trial().observe(initial.copy(sent = 1), 1000) == CheckStage.CANCELLED)
    check(trial().observe(null, 1000) == CheckStage.CANCELLED)
    check(!stalled().claim(key, progress, 9500))
    for (ambiguous in listOf(-1L, -2L, -3L, -5L, -6L, -7L, 0L)) {
        check(stalled().result(progress, 9500, ambiguous, 1) == CheckStage.UNKNOWN)
    }
    for (unknown in listOf(-4L, -8L)) {
        check(stalled().result(progress, 9500, unknown, 0) == CheckStage.UNKNOWN)
    }
    check(stalled().result(progress, 9500, 100, 0) == CheckStage.REPLY)
    fun first(): ReserveTrial {
        val t = stalled()
        check(t.result(progress, 9500, -4, 2) == CheckStage.PROBE)
        check(t.service == "cloudflare")
        check(!t.verified)
        return t
    }
    check(first().result(progress, 10000, 50, 0) == CheckStage.REPLY)
    check(first().result(progress, 10000, -8, 3) == CheckStage.UNKNOWN)
    check(first().result(progress.copy(received = 910), 10000, -8, 2) == CheckStage.REPLY)
    fun verified(): ReserveTrial {
        val t = first()
        check(t.result(progress, 10000, -8, 2) == CheckStage.VERIFIED)
        return t
    }
    for (changed in listOf(progress.copy(node = 9), progress.copy(session = 10),
        progress.copy(epoch = 6), progress.copy(revision = 8), progress.copy(route = 12),
        progress.copy(conditions = 20), progress.copy(network = 9))) {
        check(first().result(changed, 10000, -8, 2) == CheckStage.CANCELLED)
        check(!verified().claim(key, changed, 10200))
    }
    check(!verified().claim(key.copy(target = 27), progress, 10500))
    check(!verified().claim(key, progress, 16000))
    check(!verified().claim(key, progress.copy(received = 901), 10200))
    val good = verified()
    check(good.claim(key, progress, 10500))
    check(!good.claim(key, progress, 10501))
    println("Android reserve consent, passive TUN, two services, route identity and expiry OK")
}
