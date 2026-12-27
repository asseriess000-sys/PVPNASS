package online.pvpnass.client

fun main() {
    val now = 1_800_000_000_000L
    val soon = now + 60_000
    val edge = now + ExpiryPolicy.WINDOW_MS
    val later = edge + 1
    fun plan(values: List<Long>, previous: Set<Long> = emptySet(), time: Long = now) =
        checkNotNull(ExpiryPolicy.read(mapOf("dates" to values, "language" to "ru"), previous, time))

    val list = listOf(soon, edge, later, edge, now, now - 1)
    val first = plan(list)
    check(first.dates == setOf(soon, edge, later))
    check(first.due(now) == setOf(soon, edge))
    check(first.next(now, true) == soon - ExpiryPolicy.WINDOW_MS)
    check(first.next(now, false) == now + 1)
    val seen = first.delivered(now)
    check(seen.due(now).isEmpty())
    check(seen.due(now + 1) == setOf(later))
    check(plan(list, seen.notified).due(now).isEmpty())
    check(plan(listOf(later), seen.notified).notified.isEmpty())
    check(plan(emptyList(), seen.notified).next(now, true) == null)
    check(plan(list, seen.notified, later + 1).dates.isEmpty())
    check(plan(listOf(soon, later), seen.notified, now + 1).due(now + 1) == setOf(later))

    val valid = mapOf("dates" to list, "language" to "en")
    check(ExpiryPolicy.read(valid, emptySet(), now)?.language == "en")
    for (invalid in listOf(
        valid + ("url" to "unused"),
        valid + ("language" to "xx"),
        valid + ("dates" to listOf("private")),
        valid + ("dates" to listOf(-1L)),
        valid + ("dates" to listOf(Long.MAX_VALUE)),
        valid + ("dates" to List(ExpiryPolicy.MAX_DATES + 1) { edge }),
    )) check(ExpiryPolicy.read(invalid, emptySet(), now) == null)
    println("Local subscription expiry policy passed")
}
