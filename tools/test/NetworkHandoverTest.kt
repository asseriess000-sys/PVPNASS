package online.pvpnass.client

import java.net.InetAddress

// Запускается на JVM без Android и без сетевых интерфейсов.
fun main() {
    testSleepSnapshot()
    check(!refreshNotification { throw SecurityException("notification unavailable") })
    check(!refreshNotification { throw IllegalStateException("tile detached") })
    check(refreshNotification { })
    check(sessionSeconds(100L, 50100L) == 50L)
    check(sessionSeconds(100L, 58670L) == 58L)
    check(sessionSeconds(100L, 99L) == 0L)
    check(!canRestoreProfile(5, 0))
    check(!canRestoreProfile(-1, PROFILE_REVISION))
    check(canRestoreProfile(5, PROFILE_REVISION))
    check(targetProxy("connect", "proxy", false))
    for (mode in listOf(null, "all", "allow", "deny", "unknown")) {
        check(!targetProxy("connect", mode, false))
        check(targetProxy("stop", mode, true))
    }
    check(!targetProxy("stop", "proxy", false))
    check(!targetProxy("restore", "proxy", true))
    check(isActivePhase("connecting") && isActivePhase("connected") && isActivePhase("disconnecting"))
    check(!isActivePhase("error") && !isActivePhase("disconnected"))
    check(!validPolicy(1500, "proxy", emptyList(), "own"))
    val generation = StopGeneration()
    val first = generation.current
    generation.stop(managed = true)
    check(generation.accepts(first))
    generation.stop(managed = false)
    check(!generation.accepts(first) && generation.accepts(null))
    check(generation.accepts(generation.current))
    check(validPolicy(1500, "all", emptyList(), "own"))
    check(validPolicy(1280, "allow", listOf("app"), "own"))
    check(validPolicy(1380, "deny", listOf("app"), "own"))
    check(!validPolicy(1400, "allow", emptyList(), "own"))
    check(!validPolicy(1420, "deny", listOf("own"), "own"))
    check(!validPolicy(1280, "all", listOf("app"), "own"))
    check(!validPolicy(1279, "deny", emptyList(), "own"))
    check(!validPolicy(1500, "unknown", emptyList(), "own"))
    val budget = RecoveryBudget()
    var time = 0L
    repeat(4) { i ->
        budget.started(time)
        time += 1000L
        budget.healthy(time)
        check(budget.failed(time))
        val backoff = 1000L shl i
        check(budget.pending && budget.delay(time) == backoff)
        check(budget.delay(time + 500L) == backoff - 500L)
        time += backoff
        check(budget.delay(time) == 0L)
    }
    check(!budget.failed(time))
    budget.started(time)
    budget.healthy(time + 30_000L)
    check(budget.failed(time + 31_000L) && budget.delay(time + 31_000L) == 1000L)
    check(sampleInterval(true, true, true) == 1L)
    check(sampleInterval(false, true, true) == 5L)
    check(sampleInterval(false, true, false) == 15L)
    check(sampleInterval(true, false, true) == 15L)
    val timers = mutableListOf<() -> Unit>()
    var restarts = 0
    var offline = false
    var bound: String? = null
    val change = NetworkHandover<String>(
        later = { timers.add(it) },
        bind = { bound = it },
        waiting = { offline = true },
        resume = { offline = false },
        restart = { restarts++; offline = false },
    )
    fun settle() {
        timers.forEach { it() }
        timers.clear()
    }
    change.available("wifi")
    change.lost("wifi")
    change.available("wifi")
    settle()
    check(restarts == 0 && !offline)
    change.available("lte")
    change.lost("wifi")
    change.available("wifi")
    settle()
    check(restarts == 0 && bound == "wifi")
    change.lost("wifi")
    settle()
    check(offline && bound == null)
    change.available("lte")
    change.available("lte")
    settle()
    check(!offline && restarts == 1 && bound == "lte")
    change.available("wifi")
    change.reset()
    change.available("wifi")
    settle()
    check(restarts == 1)
    check(isCellularPath(true, false, false))
    check(!isCellularPath(true, true, false))
    check(!isCellularPath(true, false, true))
    check(!isCellularPath(false, false, false))
    change.reset()
    check(sampleInterval(false, true, false, watching = true) == 5L)
    check(sampleInterval(false, false, false, watching = true) == 15L)
    fun adaptive(cell: Boolean = false, wifi: Boolean = true, vpn: Boolean = false,
        metered: Boolean = true, validated: Boolean = false,
        portal: Boolean = false, internet: Boolean = true) =
        groupMode(cell, wifi, vpn, metered, validated, portal, internet)
    check(adaptive() == GroupMode.WATCH_PROVIDER)
    check(adaptive(validated = true) == GroupMode.PROVIDER)
    check(adaptive(metered = false) == GroupMode.PROVIDER)
    check(adaptive(portal = true) == GroupMode.PROVIDER)
    check(adaptive(internet = false) == GroupMode.PROVIDER)
    check(adaptive(vpn = true) == GroupMode.PROVIDER)
    check(adaptive(cell = true, wifi = true) == GroupMode.PROVIDER)
    check(adaptive(wifi = false) == GroupMode.PROVIDER)
    check(adaptive(cell = true, wifi = false) == GroupMode.MOBILE)
    check(adaptive(cell = true, wifi = false, validated = true, metered = false) ==
        GroupMode.WATCH_PROVIDER)
    change.start("mobile", true)
    check(change.network == "mobile")
    change.available("mobile")
    change.capabilities("mobile", true)
    settle()
    check(change.cellular && restarts == 1)
    change.available("wifi")
    change.capabilities("wifi", false)
    change.capabilities("mobile", true)
    settle()
    check(!change.cellular && restarts == 2 && change.network == "wifi")
    change.available("mobile")
    change.capabilities("mobile", true)
    change.available("wifi")
    change.capabilities("wifi", false)
    settle()
    check(!change.cellular && restarts == 2)
    change.lost("wifi")
    settle()
    change.available("lte")
    change.capabilities("lte", true)
    change.capabilities("lte", true)
    settle()
    check(change.cellular && restarts == 3)
    change.reset()
    change.available("first")
    change.capabilities("first", true)
    settle()
    check(change.cellular && restarts == 4)
    change.capabilities("first", false)
    change.reset()
    settle()
    check(!change.cellular && restarts == 4)
    check(sampleInterval(false, true, false, selecting = true) == 2L)
    check(sampleInterval(true, false, true, selecting = true) == 6L)
    check(sampleInterval(false, false, false, selecting = true, watching = true) == 6L)
    check(sampleInterval(false, false, false, selecting = false, watching = true) == 15L)
    change.startOffline()
    check(!change.ready && offline && bound == null)
    change.available("wifi")
    change.lost("wifi")
    settle()
    check(!change.ready && offline && restarts == 4)
    change.available("sim")
    change.capabilities("sim", true)
    change.available("sim")
    settle()
    check(change.ready && change.cellular && restarts == 5 && !offline)
    change.lost("sim")
    change.available("sim")
    settle()
    check(change.ready && restarts == 5)
    repeat(100) {
        change.available("wifi-$it")
        change.capabilities("wifi-$it", false)
        change.lost("wifi-$it")
        change.capabilities("sim", false)
    }
    change.available("wifi")
    change.capabilities("wifi", false)
    settle()
    check(change.ready && !change.cellular && restarts == 6)
    change.startOffline()
    change.available("mobile")
    change.reset()
    settle()
    check(!change.ready && restarts == 6)
    // Одинаковый транспорт, другая физическая сеть. Нет callback.
    change.start("home", false)
    repeat(5) { change.reconcile("hotspot", false) }
    check(!change.ready && bound == "hotspot" && change.currentNetwork == "hotspot")
    change.reconcile("home", false) // старый снимок во время перехода
    settle()
    check(change.ready && change.network == "hotspot" && restarts == 7)
    repeat(20) { change.reconcile("hotspot", false) }
    settle()
    check(restarts == 7)
    change.lost("hotspot")
    settle()
    check(offline && !change.ready)
    change.reconcile("home", false)
    settle()
    check(change.network == "home" && change.ready && !offline && restarts == 8)
    change.startOffline()
    change.reconcile("sim", true)
    settle()
    check(change.ready && change.cellular && restarts == 9)
    change.reconcile("home", false)
    change.reset()
    settle()
    check(!change.ready && restarts == 9)

    // Меняется адрес в прежней сети. Только адреса из памяти, без DNS.
    fun ip(last: Int) = InetAddress.getByAddress(byteArrayOf(10, 0, 0, last.toByte()))
    val ipv6 = InetAddress.getByAddress(ByteArray(16).apply { this[0] = 0x20 })
    change.start("wifi", false)
    change.addresses("wifi", setOf(ip(1), ipv6))
    change.addresses("wifi", setOf(ipv6, ip(1)))
    change.addresses("other", setOf(ip(2)))
    change.addresses("wifi", emptySet())
    settle()
    check(change.ready && restarts == 9)
    repeat(100) { change.addresses("wifi", setOf(ip(it + 2), ipv6)) }
    change.capabilities("wifi", false)
    check(!change.ready)
    settle()
    check(change.ready && restarts == 10)
    change.lost("wifi")
    settle()
    check(offline && !change.ready)
    change.available("wifi")
    check(!change.ready)
    settle()
    check(!offline && change.ready && restarts == 11)
    change.addresses("wifi", setOf(ip(6)))
    change.reset()
    settle()
    check(!change.ready && restarts == 11)
    // У старой сети не было снимка IP. При возвращении первый адрес
    // приходит до окончания таймера ожидания.
    change.start("wifi", false)
    change.lost("wifi")
    settle()
    change.available("wifi")
    change.addresses("wifi", setOf(ip(3)))
    settle()
    check(change.ready && restarts == 12)
    println("Android network handover OK")
}

private fun testSleepSnapshot() {
    val clock = PathChecks()
    check(clock.poll(0, true) == PathChecks.Read.ADDRESSES)
    check(clock.poll(1000, true) == PathChecks.Read.SKIP)
    check(clock.poll(2500, true) == PathChecks.Read.NETWORK)
    check(clock.poll(2600, false) == PathChecks.Read.SKIP)
    check(clock.poll(2700, true) == PathChecks.Read.ADDRESSES)
    check(clock.poll(3000, true) == PathChecks.Read.SKIP)
    check(clock.poll(18000, false) == PathChecks.Read.NETWORK)
    check(clock.poll(33000, false) == PathChecks.Read.NETWORK)
    check(clock.poll(48000, true) == PathChecks.Read.ADDRESSES)
    check(clock.poll(63000, true) == PathChecks.Read.NETWORK)
    // Усыпление процесса без единого отсчёта с выключенным экраном.
    check(clock.poll(95000, true) == PathChecks.Read.ADDRESSES)
    clock.force()
    check(clock.poll(95001, true) == PathChecks.Read.ADDRESSES)

    fun ip(last: Int) = InetAddress.getByAddress(byteArrayOf(10, 0, 0, last.toByte()))
    val v6 = InetAddress.getByAddress(ByteArray(16).apply { this[0] = 0x20 })
    val later = mutableListOf<() -> Unit>()
    fun settle() {
        later.toList().forEach { it() }
        later.clear()
    }
    val bound = mutableListOf<String?>()
    var restarts = 0
    var reads = 0
    var scans = 0
    val change = NetworkHandover<String>(
        later = { later.add(it) }, bind = { bound.add(it) },
        waiting = {}, resume = {}, restart = { restarts++ },
    )
    var choices = listOf("wifi", "sim")
    fun inspect(active: String?, refresh: Boolean, addresses: Set<InetAddress>?) {
        change.inspect(active, refresh,
            physical = { if (it in choices) it == "sim" else null },
            available = { scans++; choices },
            localAddresses = { reads++; addresses },
        )
    }
    for (active in listOf("wifi", "vpn", null)) {
        val before = restarts
        val oldReads = reads
        change.start("wifi", false, setOf(ip(1), v6))
        repeat(1000) { inspect(active, false, setOf(ip(2))) }
        check(reads == oldReads && scans == 0)
        inspect(active, true, setOf(v6, ip(1)))
        inspect(active, true, null)
        inspect(active, true, emptySet())
        settle()
        check(change.ready && restarts == before)
        inspect(active, true, setOf(ip(2), v6))
        repeat(100) { inspect(active, true, setOf(v6, ip(2))) }
        check(!change.ready && scans == 0)
        settle()
        check(change.ready && restarts == before + 1)
        inspect(active, true, setOf(ip(2), v6))
        settle()
        check(restarts == before + 1)
    }
    check(bound == listOf("wifi", "wifi", "wifi"))
    // Старый снимок нельзя использовать против только что полученного callback.
    change.available("sim")
    change.capabilities("sim", true)
    inspect("wifi", true, setOf(ip(3)))
    settle()
    check(change.cellular && change.network == "sim" && restarts == 4)
    inspect("vpn", true, setOf(ip(4))) // первый IP новой SIM
    settle()
    check(restarts == 4)
    choices = listOf("wifi", "wifi2")
    inspect("vpn", true, setOf(ip(1)))
    settle()
    check(!change.ready && scans == 1 && restarts == 4)
    choices = listOf("wifi")
    inspect("vpn", true, setOf(ip(1)))
    settle()
    check(change.ready && change.network == "wifi" && scans == 2 && restarts == 5)
    inspect("vpn", true, setOf(ip(1)))
    inspect("vpn", true, setOf(ip(2)))
    change.reset()
    settle()
    check(!change.ready && restarts == 5)
    // При пробуждении Android может сообщать старую сеть по умолчанию.
    // По её capabilities уже видно, что это не физический путь.
    change.start("wifi", false)
    choices = emptyList()
    inspect("wifi", true, null)
    settle()
    check(!change.ready && bound.last() == null)
    choices = listOf("sim")
    inspect("wifi", true, null)
    settle()
    check(change.ready && change.cellular && change.network == "sim" && restarts == 6)
    // Изменился тип транспорта, а идентификатор Network остался прежним.
    change.start("sim", false)
    inspect("sim", true, null)
    settle()
    check(change.ready && change.cellular && restarts == 7)
    println("Android idle, missed address events and VPN defaults OK")
}
