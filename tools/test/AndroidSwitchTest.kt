package online.pvpnass.client

// Проверяем очередь службы без Android, сети и настоящего TUN.
private fun settings() {
    val policy = TunnelSettings(
        mode = "allow", apps = mapOf("a" to 10, "b" to 20),
        mtu = 1412, automatic = true, metered = false, wake = false, screenStop = false,
        alwaysOn = true, lockdown = false, ports = mapOf("socks" to 11080),
        routes = RoutePlan.build(listOf("192.0.2.0/24", "203.0.113.0/24"), false, 35, false),
    )
    val reordered = policy.copy(
        apps = mapOf("b" to 20, "a" to 10),
        routes = RoutePlan.build(listOf("203.0.113.0/24", "192.0.2.0/24"), false, 35, false),
    )
    check(policy.compatible(reordered))
    val state = mapOf<String, Any?>(
        "phase" to "connected", "node" to 7L, "sessionSeq" to 19L,
        "stopEpoch" to 5L, "error" to null, "proxyOnly" to false,
    )
    check(appSession(state, 7L, 5L, false) == 19L)
    check(appSession(state, 7L, 6L, false) == null)
    check(appSession(state, 9L, 5L, false) == null)
    check(appSession(state, 7L, 5L, true) == null)
    for (change in listOf(
        "phase" to "connecting", "phase" to "disconnected", "phase" to "disconnecting",
        "error" to "trafficBlocked", "error" to "cleanupFailed", "proxyOnly" to true,
        "sessionSeq" to 0L, "sessionSeq" to null, "node" to null,
    )) check(appSession(state + change, 7L, 5L, false) == null)
    check(appSession(state + ("sessionSeq" to 21L), 7L, 5L, false) != 19L)
    val draft = mapOf("mode" to "allow", "packages" to listOf("b", "a"))
    val flags = mapOf("alwaysOn" to true, "lockdown" to true)
    // У ОС уже изменена блокировка, у открытого интерфейса прежний список.
    // Наружу не должны попасть сами имена, UID и прочие параметры.
    check(policy.appReport(draft, flags) == mapOf(
        "mode" to "allow", "count" to 2, "sameSelection" to true,
        "alwaysOn" to true, "lockdown" to true,
    ))
    check(policy.appReport(draft + ("packages" to listOf("b", "c")), flags)
        ?.get("sameSelection") == false)
    check(policy.appReport(draft + ("mode" to "deny"), flags)?.get("sameSelection") == false)
    check(policy.appReport(draft + ("packages" to listOf("a", "a")), flags) == null)
    check(policy.appReport(draft + ("packages" to listOf(10, 20)), flags) == null)
    check(policy.appReport(draft + ("mode" to "proxy"), flags) == null)
    check(policy.appReport(draft, null) == mapOf(
        "mode" to "allow", "count" to 2, "sameSelection" to true,
        "alwaysOn" to null, "lockdown" to null,
    ))
    val all = policy.copy(mode = "all", apps = emptyMap())
    check(all.appReport(mapOf("mode" to "all", "packages" to emptyList<String>()), flags)
        ?.get("sameSelection") == true)
    for (change in listOf(
        policy.copy(mode = "deny"), policy.copy(mode = "proxy"),
        policy.copy(apps = mapOf("a" to 10)), policy.copy(apps = mapOf("a" to 10, "b" to 21)),
        policy.copy(mtu = 1420), policy.copy(automatic = false), policy.copy(metered = true),
        policy.copy(wake = true), policy.copy(screenStop = true),
        policy.copy(alwaysOn = false), policy.copy(alwaysOn = null), policy.copy(lockdown = true),
        policy.copy(ports = emptyMap()), policy.copy(ports = mapOf("socks" to 10808)),
        policy.copy(ports = mapOf("http" to 11080)), policy.copy(ports = policy.ports + ("dns" to 1053)),
        policy.copy(routes = RoutePlan.build(emptyList(), true, 35, false)),
        policy.copy(routes = policy.routes.copy(includes = policy.routes.includes.dropLast(1))),
        policy.copy(routes = policy.routes.copy(excludes = policy.routes.excludes.dropLast(1))),
    )) check(!policy.compatible(change))
}

private class Trial {
    val actions = mutableListOf<String>()
    private val stops = StopGeneration()
    private val epoch = stops.current
    var manualStop: String? = null
    var failStop: String? = null
    var failStart = emptySet<String>()
    var running: String? = "old"
    var held = false
    val traffic = SessionTraffic().apply { record(3, 5) }
    private fun record(step: String) {
        actions.add(step)
        if (manualStop == step) stops.stop(managed = false)
    }

    fun run(restore: Boolean = true): String? {
        if (manualStop == "before") stops.stop(managed = false)
        return replaceCore(
            previous = "old", target = "new", restore = restore,
            active = { stops.accepts(epoch) },
            stop = {
                val name = checkNotNull(running)
                traffic.finishCore(if (name == "old") 10 else 7, if (name == "old") 20 else 9)
                running = null
                record("stop " + name)
                failStop != name
            },
            start = {
                check(running == null)
                running = it
                record("start " + it)
                // Включая сбой в самом конце, когда ядро уже запущено.
                if (it in failStart) error("portUnavailable")
            },
            block = { held = true; record("hold") },
        )
    }
}

private fun firstStartFailure() {
    val stop = StopGeneration()
    val epoch = stop.current
    // У первого запуска и запуска после ожидания сети один результат.
    // Освободить можно только с явной командой или без открытого TUN.
    for (busy in listOf(false, true)) {
        check(failedStart(active = true, tunnel = false, recovering = false, portBusy = busy)
            == StartFailure.FINISH)
        check(failedStart(active = true, tunnel = true, recovering = false, portBusy = busy)
            == StartFailure.HOLD)
        check(failedStart(active = true, tunnel = true, recovering = true, portBusy = busy)
            == if (busy) StartFailure.HOLD else StartFailure.RETRY)
    }
    val ticket = 17
    check(currentNotification(ticket, null)) // команда из приложения
    check(currentNotification(ticket, ticket)) // та же кнопка в шторке
    check(!currentNotification(ticket, ticket - 2))
    check(!useVpnSettings(false, false, true))
    check(useVpnSettings(true, false, true))
    stop.stop(managed = false)
    for (destroyed in listOf(false, true)) {
        for (tunnel in listOf(false, true)) {
            val active = !destroyed && stop.accepts(if (destroyed) stop.current else epoch)
            check(failedStart(active, tunnel, recovering = false, portBusy = false)
                == StartFailure.STOPPING)
            check(failedStart(active, tunnel, recovering = true, portBusy = false)
                == StartFailure.STOPPING)
        }
    }
}

fun main() {
    settings()
    firstStartFailure()
    Trial().apply {
        check(run() == null && running == "new")
        check(actions == listOf("stop old", "start new"))
        traffic.record(100, 200)
        check(traffic.sent == 110L && traffic.received == 220L)
    }
    Trial().apply {
        failStart = setOf("new")
        check(run() == "portUnavailable" && running == "old")
        check(actions == listOf("stop old", "start new", "stop new", "start old"))
        traffic.record(1, 2)
        check(traffic.sent == 18L && traffic.received == 31L)
    }
    Trial().apply {
        failStart = setOf("new")
        check(run(restore = false) == "trafficBlocked")
        check(running == null && held && "start old" !in actions)
    }
    Trial().apply {
        failStart = setOf("new", "old")
        check(run() == "trafficBlocked")
        check(running == null && held)
        check(actions == listOf("stop old", "start new", "stop new", "start old", "stop old", "hold"))
    }
    for (failed in listOf("old", "new")) Trial().apply {
        failStart = setOf("new")
        failStop = failed
        check(run() == "cleanupFailed" && held && "start old" !in actions)
        if (failed == "old") check("start new" !in actions)
    }
    for (step in listOf("before", "stop old", "start new", "stop new", "start old")) Trial().apply {
        manualStop = step
        failStart = setOf("new")
        check(run() == "selectionChanged")
        check(!held)
        check(if (step == "before") actions.isEmpty() else actions.last() == step)
    }
    println("Android in-place switch, settings, rollback, stop priority and traffic accounting OK")
}
