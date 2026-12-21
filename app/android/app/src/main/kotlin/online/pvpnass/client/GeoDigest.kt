package online.pvpnass.client

import java.io.InputStream
import java.security.MessageDigest

/** Не держим распакованную базу в памяти. Проверка не пишет на диск. */
internal object GeoDigest {
    const val maxBytes = 64 * 1024 * 1024

    data class Result(val bytes: Int, val sha: String)

    fun read(
        input: InputStream,
        active: () -> Boolean,
        progress: (Int) -> Unit
    ): Result? {
        val hash = MessageDigest.getInstance("SHA-256")
        val block = ByteArray(64 * 1024)
        var total = 0
        var sent = 0
        while (active()) {
            val read = input.read(block)
            if (read < 0) {
                val digits = "0123456789abcdef"
                val text = buildString(64) {
                    for (byte in hash.digest()) {
                        val value = byte.toInt() and 255
                        append(digits[value ushr 4])
                        append(digits[value and 15])
                    }
                }
                return Result(total, text)
            }
            require(read > 0 && read <= maxBytes - total)
            hash.update(block, 0, read)
            total += read
            if (total - sent >= 256 * 1024) {
                progress(total)
                sent = total
            }
        }
        return null
    }
}
