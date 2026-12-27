package online.pvpnass.client

import javax.crypto.KeyGenerator

private fun powerAndNetwork() {
    val values = listOf(false, true)
    for (flag in listOf(null, false, true)) for (proxy in values) for (system in values) {
        check(useVpnSettings(flag, proxy, system) == (flag == true && !proxy && system))
    }
    check(runCatching { PowerSchedule(true, true, 35) }.isFailure)
    for (sdk in listOf(24, 28, 29, 33, 35, 37)) {
        for (requested in values) {
            val screen = PowerSchedule(false, requested, sdk)
            check(screen.listen == (requested && sdk >= 29))
            check(screen.update(true, false, 0) == PowerSchedule.Action.KEEP)
            for (interactive in values) for (locked in values) for (alwaysOn in values) {
                for (lockdown in values) {
                    val expected = screen.listen && !interactive && locked && !alwaysOn && !lockdown
                    check(screen.shouldStop({ interactive }, { locked }, { alwaysOn }, { lockdown }) == expected)
                }
            }
            check(!screen.shouldStop({ false }, { true }, { false }, { error("unknown") }))
            check(!screen.shouldStop({ false }, { true }, { error("unknown") }, { false }))
            screen.close()
            check(!screen.shouldStop({ false }, { true }, { false }, { false }))
        }
    }

    val wake = PowerSchedule(true, false, 35)
    var now = 0L
    var expires = 0L
    var acquired = 0
    var released = 0
    var restarted = 0
    var interrupted = 0
    val held: () -> Boolean = { expires > now }
    fun update(running: Boolean) {
        when (wake.update(running, held(), now)) {
            PowerSchedule.Action.ACQUIRE -> { acquired++; expires = now + wake.remaining(now) }
            PowerSchedule.Action.RELEASE -> { released++; expires = 0L }
            PowerSchedule.Action.KEEP -> Unit
        }
    }
    val timers = mutableListOf<() -> Unit>()
    val path = NetworkHandover<Int>(
        later = { timers.add(it) }, bind = {},
        waiting = { interrupted++; update(false) },
        resume = { update(true) },
        restart = { update(false); restarted++; update(true) },
    )
    fun settle() {
        now += 650
        timers.forEach { it() }
        timers.clear()
    }
    path.startOffline()
    check(!held() && !path.ready && acquired == 0)
    path.available(0)
    settle()
    check(held() && path.ready && acquired == 1)
    val deadline = now + PowerSchedule.TIMEOUT
    now += 480_000
    update(true)
    check(held() && acquired == 1)
    // Потеря сети освобождает CPU. Возврат не продлевает срок.
    path.lost(0)
    settle()
    check(!held() && released == 1)
    path.available(0)
    settle()
    check(held() && acquired == 2 && expires == deadline)
    now = deadline
    check(!held() && wake.remaining(now) == 0L)
    repeat(1000) { update(true) }
    check(!held() && acquired == 2)
    repeat(1000) { i ->
        path.lost(i)
        path.available(i)
        settle()
        check(!held() && path.ready && restarted == i + 2)
        path.lost(i)
        settle()
        check(!held() && !path.ready)
        path.available(i + 1)
        path.capabilities(i + 1, i % 2 == 0)
        settle()
        check(!held() && path.ready && restarted == i + 3)
    }
    check(interrupted == 1002 && restarted == 1002 && released == 1 && acquired == 2)
    check(sessionSeconds(0, now) == now / 1000L)
    path.available(1001)
    path.reset()
    wake.close()
    update(false)
    val finalCount = acquired
    settle()
    repeat(100) { update(true) }
    check(!held() && acquired == finalCount && restarted == 1002 && released == 1)
    val interruptedWake = PowerSchedule(true, false, 35)
    check(interruptedWake.update(true, false, 0) == PowerSchedule.Action.ACQUIRE)
    // Если ОС сняла блокировку раньше, штатный опрос не возобновляет её.
    check(interruptedWake.update(true, false, 1) == PowerSchedule.Action.KEEP)
    interruptedWake.close()
    check(interruptedWake.update(true, true, 2) == PowerSchedule.Action.RELEASE)
    println("Android wake lease, screen lock and 1000 network transitions OK")
}

private fun commands() {
    val generator = KeyGenerator.getInstance("HmacSHA256").apply { init(256) }
    val current = generator.generateKey()
    val replaced = generator.generateKey()
    val names = listOf("connect", "open", "disconnect", "close", "toggle").map { it + "_without_ui" }
    for (op in names) {
        val link = AutomationPolicy.command(op, current)
        check(AutomationPolicy.verify(link, true) { current } == op)
        check(AutomationPolicy.verify(link, false) { error("Disabled") } == null)
        check(AutomationPolicy.verify(link, true) { null } == null)
        check(AutomationPolicy.verify(link, true) { replaced } == null)
        for (replacement in names - op) {
            check(AutomationPolicy.verify(link.replace(op, replacement), true) { current } == null)
        }
        for (bad in listOf(null, "", "pvpnass://$op", "pvpnass://$op#", link + "&extra",
            link + "/", link.replace('#', '?'), link.replace("pvpnass:", "wrong:"),
            link.replace("://", "://x@"), link.replace("://", ":///"), link.replace("#", "/#"),
            link.replace("#", "%23"), link.uppercase(), link.dropLast(1))) {
            check(AutomationPolicy.verify(bad, true) { error("Invalid format") } == null)
        }
        fun plan(phase: String, proxy: Boolean = false, allowed: Boolean = true,
                 saved: Boolean = true, protected: Boolean = false) =
            AutomationPolicy.action(op, phase, proxy, allowed, saved, protected)
        check(plan("connected", protected = true) == null)
        check(plan("disconnected", saved = false) == null)
        check(plan("error", saved = false) == null)
        check(plan("disconnecting") == null && plan("connecting") == null)
        check(plan("disconnected", allowed = false) == null)
        check(plan("connected", allowed = false) == null)
        check(plan("connected", proxy = true) == null)
        check(plan("connected") == if (op in names.take(2)) null else "stop")
        check(plan("disconnected") == if (op in names.subList(2, 4)) null else "restore")
    }
    check(runCatching { AutomationPolicy.command("connect", current) }.isFailure)
    println("Android automation signatures, permissions, revocation and operation scope OK")
}

// JVM, только числовые адреса и модели. VpnService и сеть не используются.
private fun RoutePlan.inVpn(text: String): Boolean {
    val host = RoutePrefix.parse(text)
    val include = includes.filter { it.contains(host) }.maxOfOrNull { it.bits } ?: -1
    val exclude = excludes.filter { it.contains(host) }.maxOfOrNull { it.bits } ?: -1
    return include > exclude
}

fun main() {
    val session = mapOf("node" to 3L, "phase" to "connected", "stopEpoch" to 1L)
    val args = mapOf("node" to 3, "service" to "google", "timeout" to 5)
    val check = checkNotNull(ActiveCheckRequest.parse(args, session))
    check(check.matches(session))
    check(!check.matches(session + ("node" to 4L)))
    check(!check.matches(session + ("phase" to "disconnecting")))
    check(!check.matches(session + ("proxyOnly" to true)))
    check(!check.matches(session + ("stopEpoch" to 2L)))
    val previousCheck = checkNotNull(ActiveCheckRequest.parse(args, session + ("sessionSeq" to 9L)))
    check(previousCheck.matches(session + mapOf("sessionSeq" to 9L, "eventSeq" to 15L)))
    check(!previousCheck.matches(session + ("sessionSeq" to 10L)))
    check(ActiveCheckRequest.parse(args, session + ("proxyOnly" to true)) != null)
    check(ActiveCheckRequest.parse(args + ("node" to 3.0), session) == null)
    check(ActiveCheckRequest.parse(args + ("node" to 4), session) == null)
    check(ActiveCheckRequest.parse(args + ("timeout" to 21), session) == null)
    check(ActiveCheckRequest.parse(args + ("timeout" to 0), session) == null)
    check(ActiveCheckRequest.parse(args + ("service" to "x".repeat(513)), session) == null)
    check(ActiveCheckRequest.parse(args + ("tag" to "other"), session) == null)
    check(ActiveCheckRequest.parse(args, session + ("phase" to "connecting")) == null)
    check(ActiveCheckRequest.rejection(args, session + ("phase" to "connecting")) == -5L)
    check(ActiveCheckRequest.rejection(args, session - "stopEpoch") == -5L)
    check(ActiveCheckRequest.rejection(args + ("node" to 4), session) == -5L)
    check(ActiveCheckRequest.rejection(args + ("timeout" to 21), session) == -6L)
    check(ActiveCheckRequest.rejection(args + ("tag" to "other"), session) == -6L)
    check(currentNotification(47, 47))
    check(!currentNotification(47, 45))
    check(!currentNotification(0, 0))
    check(!currentNotification(47, 0))
    check(currentNotification(0, null) && currentNotification(47, null))
    val windows = AndroidWindows<Int>()
    val launcher = Any()
    val share = Any()
    windows.attach(launcher, 1)
    repeat(1000) {
        windows.start(launcher)
        windows.start(launcher)
        windows.attach(share, 2)
        windows.start(share)
        check(windows.targets(false) == listOf(1, 2))
        windows.stop(launcher)
        check(windows.visible && windows.targets(false) == listOf(2))
        check(windows.targets(true) == listOf(1, 2))
        windows.detach(share)
        windows.attach(share, 3)
        check(windows.targets(false) == listOf(3))
        windows.start(launcher)
        windows.stop(share)
        windows.detach(share)
        check(windows.visible && windows.targets(false) == listOf(1))
        windows.stop(launcher)
        check(!windows.visible && windows.targets(false).isEmpty())
    }
    windows.detach(launcher)
    check(windows.targets(true).isEmpty())
    val permission = PermissionRequest()
    val cancelled = permission.begin(PermissionRequest.Step.NOTIFICATIONS)
    permission.cancel()
    val vpn = permission.begin(PermissionRequest.Step.VPN)
    check(!permission.finish(PermissionRequest.Step.NOTIFICATIONS, cancelled))
    check(!permission.finish(PermissionRequest.Step.NOTIFICATIONS, vpn))
    check(permission.finish(PermissionRequest.Step.VPN, vpn))
    check(!permission.finish(PermissionRequest.Step.VPN, vpn))
    val previous = permission.begin(PermissionRequest.Step.VPN)
    val newWindow = PermissionRequest()
    val current = newWindow.begin(PermissionRequest.Step.VPN)
    check(!newWindow.finish(PermissionRequest.Step.VPN, previous))
    check(newWindow.finish(PermissionRequest.Step.VPN, current))
    repeat(20000) {
        val code = permission.begin(PermissionRequest.Step.VPN)
        check(code in 0x5100..<0x7f00)
        check(permission.finish(PermissionRequest.Step.VPN, code))
    }
    powerAndNetwork()
    commands()
    check(tunnelMtu(null, null) == 1280)
    check(tunnelMtu(0, 0) == 1280)
    check(tunnelMtu(0, 1500) == 1420)
    check(tunnelMtu(1492, null) == 1412)
    check(tunnelMtu(1442, 1500) == 1362)
    check(tunnelMtu(1500, 1440) == 1360)
    check(tunnelMtu(1280, 1400) == 1280)
    check(tunnelMtu(9014, 8000) == 1500)
    check(tunnelMtu(Int.MAX_VALUE, -1) == 1280)
    check(!validPolicy(1412, "all", emptyList(), "own"))
    for (mtu in 1279..1501) {
        check(validPolicy(mtu, "all", emptyList(), "own", true) == (mtu in 1280..1500))
    }
    val raw = listOf("203.0.113.0/25", "203.0.113.64/26", "203.0.113.8/32",
        "2001:db8::/32", "198.51.100.10", "2001:db8::/32", "2001:db9::1/128")
    val expected = mapOf(
        "203.0.113.1" to false, "203.0.113.127" to false, "203.0.113.128" to true,
        "198.51.100.10" to false, "198.51.100.11" to true,
        "2001:db8:ffff::1" to false, "2001:db9::1" to false, "2001:db9::2" to true,
        "10.0.0.1" to false, "192.168.10.1" to false, "172.20.2.1" to false,
        "172.19.0.1" to true, "172.19.0.2" to true, "172.19.0.4" to false,
        "fd00::f" to false, "fdfe:dcba:9876::1" to true, "fdfe:dcba:9876::4" to false,
        "198.18.0.1" to true, "fc00::3" to false, "2001:4860:4860::8888" to true,
    )
    for (sdk in listOf(24, 28, 29, 32, 33, 35, 37)) {
        val plan = RoutePlan.build(raw, true, sdk, false)
        val locked = RoutePlan.build(raw, true, sdk, true)
        check(locked.includes.size == 2 && locked.excludes.isEmpty())
        check((sdk < 33) == plan.excludes.isEmpty())
        for ((addr, included) in expected) {
            check(locked.inVpn(addr))
            check(plan.inVpn(addr) == (sdk < 29 || included)) { "Android $sdk route $addr" }
        }
        check(RoutePlan.build(emptyList(), false, sdk, false) == locked)
    }
    val legacy = RoutePlan.build(raw, true, 29, false)
    val modern = RoutePlan.build(raw, true, 33, false)
    for (i in 0..255) {
        for (addr in listOf("203.0.113.$i", "172.19.0.$i", "fdfe:dcba:9876::${i.toString(16)}")) {
            check(legacy.inVpn(addr) == modern.inVpn(addr))
        }
    }
    for (value in listOf("0.0.0.0/0","::/0","10.0.0.1/8","012.0.0.1","127.0.0.1",
        "172.19.0.2","172.19.0.0/30","192.0.2.7/33","::ffff:c000:201","fdfe:dcba:9876::1",
        "2001:db8::2/32","2001:db8::/129","2001:db8:::1","2001:db8::1::1","ff02::1",
        "example.invalid","2001:db8::1%12","2001:db8:00000::2","192.0.2.2/32/4")) {
        check(runCatching { RoutePlan.build(listOf(value), false, 35, false) }.isFailure) { value }
    }
    check(runCatching { RoutePlan.build(List(33) { "192.0.2.1" }, false, 35, false) }.isFailure)
    val upstream = setOf("wlan0", "rmnet0")
    check(SharePolicy.hotspotCandidate("ap0", false, upstream, 35))
    check(SharePolicy.hotspotCandidate("wlan1", true, upstream, 35))
    check(!SharePolicy.hotspotCandidate("wlan1", false, upstream, 35))
    for (name in listOf("tun0", "wlan0", "p2p0", "eth0", "lo", "rmnet0")) {
        check(!SharePolicy.hotspotCandidate(name, true, upstream, 35))
    }
    check(!SharePolicy.hotspotCandidate("wlan0", true, upstream, 36))
    check(!SharePolicy.privateHost("127.0.0.1") && !SharePolicy.privateHost("example.invalid"))
    check(SharePolicy.allowed("192.168.43.1", 24, "192.168.43.17"))
    check(!SharePolicy.allowed("192.168.43.0", 24, "192.168.43.17"))
    check(speedLabel(50, 25) == "75" to 0)
    check(speedLabel(999, 25) == "1.0" to 1)
    check(speedLabel(1024, 512) == "1.5" to 1)
    check(speedLabel(310, 2456) == "2.7" to 1)
    check(speedLabel(1024 * 120, 0) == "120" to 1)
    check(speedLabel(1024 * 1024, 0) == "1.0" to 2)
    check(speedLabel(Long.MAX_VALUE, Long.MAX_VALUE) == "999" to 2)
    val traffic = SessionTraffic()
    traffic.record(100, 200)
    traffic.record(null, null)
    traffic.finishCore(110, 220)
    traffic.record(120, 500)
    check(traffic.sent == 230L && traffic.received == 720L)
    traffic.finishCore(-1, null)
    traffic.record(3, 4)
    check(traffic.sent == 233L && traffic.received == 724L)
    println("Android routes, lockdown, hotspot, speed label and cumulative counters OK")
}
