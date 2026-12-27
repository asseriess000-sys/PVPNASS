package online.pvpnass.client

fun main() {
    val home = ReserveNetwork(wifi = true, cellular = false, vpn = false,
        validated = true, internet = true, portal = false)
    check(home.allows(false) && home.allows(true))
    for (uncertain in listOf(home.copy(vpn = true), home.copy(validated = false),
            home.copy(portal = true), home.copy(internet = false))) {
        check(!uncertain.allows(false) && !uncertain.allows(true))
    }
    val mobile = home.copy(wifi = false, cellular = true)
    check(!mobile.allows(false) && mobile.allows(true))
    check(!home.copy(cellular = true).allows(false))
    check(!home.copy(wifi = false).allows(false))
    val wifi = SwitchChoice(11, 12, 4, 1, false, 0, setOf(11, 12, 14))
    val both = wifi.copy(recover = true)
    val failure = both.copy(wifiMinutes = 0)
    for (invalid in listOf<() -> Unit>(
        { wifi.copy(source = 0) }, { wifi.copy(source = 12) }, { wifi.copy(epoch = -1) },
        { wifi.copy(wifiMinutes = 0) }, { wifi.copy(wifiMinutes = 21) }, { wifi.copy(wifiMinutes = -1) },
        { wifi.copy(references = setOf(11)) }, { wifi.copy(expires = -1) },
    )) check(runCatching(invalid).isFailure)

    val slot = SessionSwitchPlans<String, Int>()
    fun ready(network: Int?, clock: Long, lost: Boolean = false, node: Long = 11, epoch: Long = 4) =
        slot.candidate(node, epoch, network, clock, 900, lost)
    fun arm(choice: SwitchChoice = wifi) {
        check(slot.arm(choice, "stored-in-memory", slot.revision))
        check(!slot.arm(choice, "replacement", slot.revision))
        check(14L in slot.protectedNodes)
        check("stored-in-memory" !in slot.describe().toString())
    }
    check(!slot.armed && ready(1, 0) == null)
    arm()
    check(ready(1, 0) == null && ready(1, 59_999) == null)
    check(ready(null, 60_000) == null)
    check(ready(1, 61_000) == null && ready(1, 120_999) == null)
    check(ready(2, 121_000) == null && ready(2, 180_999) == null)
    val delayed = checkNotNull(ready(2, 181_000))
    check(delayed.payload == "stored-in-memory" && slot.claim(delayed))
    check(!slot.armed && !slot.claim(delayed) && slot.protectedNodes.isEmpty())
    check(ready(2, 500_000) == null)
    arm(wifi.copy(wifiMinutes = 20))
    check(ready(1, 0) == null && ready(1, 1_199_999) == null)
    slot.interrupted(2)
    check(ready(1, 1_200_000) != null)
    slot.interrupted(1)
    check(ready(1, 1_300_000) == null)
    check(ready(1, 10) == null && ready(1, 1_200_009) == null)
    check(ready(1, 1_200_010) != null)
    val previous = slot.revision
    slot.clear()
    check(!slot.arm(wifi, "late", previous))
    arm(failure)
    check(ready(1, 0) == null && ready(1, Long.MAX_VALUE) == null)
    val rescue = checkNotNull(ready(null, 8_000, lost = true))
    check(slot.cancel(slot.revision))
    check(!slot.claim(rescue))
    arm(both)
    check(!slot.claim(rescue) && slot.armed)
    check(!slot.cancel(previous) && slot.armed)
    slot.retain(setOf(11L, 12L, 14L, 15L))
    check(slot.armed)
    slot.retain(setOf(11L, 12L))
    check(!slot.armed)
    arm(both)
    check(ready(null, 0, lost = true, epoch = 5) == null && !slot.armed)
    arm(both)
    check(ready(null, 0, lost = true, node = 15) == null && !slot.armed)
    arm(both.copy(expires = 900))
    check(ready(null, 0, lost = true) == null && !slot.armed)
    arm(wifi)
    check(ready(null, 0, lost = true) == null)
    slot.clear()
    arm(both)
    check(slot.claim(checkNotNull(ready(null, 0, lost = true))))
    check(!slot.armed)
    println("Android consent, Wi-Fi delay, network identity, recovery and stop precedence OK")
}
