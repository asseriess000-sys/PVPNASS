package online.pvpnass.client

// Значок в строке состояния вмещает до трёх символов в верхнем ряду.
// 1000 КиБ/с уже показываем в МиБ/с, чтобы цифры не слипались.
internal fun speedLabel(up: Long, down: Long): Pair<String, Int> {
    val sum = up.coerceIn(0L, 1L shl 30) + down.coerceIn(0L, 1L shl 30)
    if (sum < 1000) return sum.toString() to 0
    val unit = if (sum < 1000 * 1024) 1 else 2
    val base = 1L shl (10 * unit)
    val tenths = (sum * 10 + base / 2) / base
    return (if (tenths < 100) "${tenths / 10}.${tenths % 10}"
        else ((sum + base / 2) / base).coerceAtMost(999).toString()) to unit
}
