package online.pvpnass.client

// Самостоятельная проверка без Android, службы, HTTP и фонового движка.
fun main() {
    val now = 1_800_000_000_000L
    val plan = SubscriptionPlan(now + 2_000, true)
    val raw = mapOf("due" to plan.due, "unmetered" to true)
    check(SubscriptionPlan.read(raw) == plan)
    check(SubscriptionPlan.read(raw + ("url" to "reserved")) == null)
    check(SubscriptionPlan.read(raw + ("due" to -1)) == null)
    check(SubscriptionPlan.read(raw + ("due" to 0.1)) == null)
    check(SubscriptionPlan.read(raw + ("due" to 0))?.due == 0L)
    check(SubscriptionPlan.read(raw - "unmetered") == null)
    check(plan.delay(now) == 2_000L)
    check(plan.delay(plan.due) == 1_800_000L)
    check(plan.delay(plan.due + 10) == 1_800_000L)
    check(plan.same(plan, now))
    check(!plan.same(plan.copy(unmetered = false), now))
    check(!plan.same(plan.copy(due = 0), now + 5_000))
    check(plan.same(plan.copy(due = now), now + 5_000))
    check(!plan.same(plan.copy(due = now), now))
    for (scheduled in listOf(false, true)) {
        for (requested in listOf(false, true)) {
            val saved = plan.copy(unmetered = scheduled)
            check(saved.networkPermitted(requested, metered = false))
            check(saved.networkPermitted(requested, metered = true) == (!scheduled && !requested))
        }
    }
    check(SubscriptionPlan.permits("disconnected", null, false))
    check(SubscriptionPlan.permits("error", "permissionDenied", false))
    check(!SubscriptionPlan.permits("disconnected", null, true))
    check(!SubscriptionPlan.permits("error", "cleanupFailed", false))
    check(!SubscriptionPlan.permits("error", "trafficBlocked", false))
    check(!SubscriptionPlan.permits("error", "unknown", false))
    val active = setOf(1L, 3L)
    check(!SubscriptionPlan.canReplace(setOf(1L), active, true, false, false))
    check(!SubscriptionPlan.canReplace(setOf(3L), active, true, false, false))
    check(SubscriptionPlan.canReplace(setOf(2L), active, true, false, false))
    check(!SubscriptionPlan.canReplace(setOf(2L), active, true, false, true))
    check(!SubscriptionPlan.canReplace(setOf(2L), emptySet(), true, false, false))
    check(!SubscriptionPlan.canReplace(setOf(1L), active, false, true, false))
    check(!SubscriptionPlan.canReplace(setOf(1L), emptySet(), false, false, false))
    check(SubscriptionPlan.canReplace(setOf(1L), emptySet(), false, true, false))
    for (phase in listOf("connecting", "connected", "disconnecting", "new", null)) {
        check(!SubscriptionPlan.permits(phase, null, false))
    }
    check(SubscriptionPlan.stale(emptySet(), 1, emptySet()))
    check(SubscriptionPlan.stale(setOf(2L), 2, emptySet()))
    check(SubscriptionPlan.stale(setOf(2L), 1, setOf("2", "3")))
    check(!SubscriptionPlan.stale(setOf(4L), 1, setOf("2", "3")))
    println("SubscriptionPlan checks passed")
}
