package online.pvpnass.client

import java.io.ByteArrayInputStream
import java.io.File
import java.io.InputStream
import java.security.MessageDigest

/** Автономная проверка чтения байтов. Не требует телефона или запуска Xray. */
fun main(args: Array<String>) {
    fun test(bytes: ByteArray) {
        val events = mutableListOf<Int>()
        val result = GeoDigest.read(ByteArrayInputStream(bytes), { true }, events::add)
        check(result != null && result.bytes == bytes.size)
        val expected = MessageDigest.getInstance("SHA-256").digest(bytes)
            .joinToString("") { "%02x".format(it.toInt() and 255) }
        check(result.sha == expected)
        check(events.size == bytes.size / (256 * 1024))
        check(events.zipWithNext().all { (first, next) -> next > first })
    }
    test(byteArrayOf())
    test(ByteArray(2_000_001) { it.toByte() })
    var running = true
    val cancelled = GeoDigest.read(ByteArrayInputStream(ByteArray(900_000)), { running }) {
        running = false
    }
    check(cancelled == null)
    val noProgress = object : InputStream() {
        override fun read(): Int = 0
        override fun read(buffer: ByteArray, offset: Int, length: Int): Int = 0
    }
    check(runCatching { GeoDigest.read(noProgress, { true }) {} }.isFailure)
    check(args.size == 1)
    for (name in listOf("geoip.dat", "geosite.dat")) {
        test(File(args.single(), name).readBytes())
    }
    println("GeoDigest checks passed")
}
