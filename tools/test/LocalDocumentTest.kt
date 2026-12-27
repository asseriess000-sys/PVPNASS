package online.pvpnass.client

import java.io.InputStream

// Синтетический поток сообщает о любом чтении сверх жёсткого предела.
private class Generated(private val maximum: Int, private val step: Int) : InputStream() {
    var consumed = 0
    override fun read(): Int = error("individual read")
    override fun read(out: ByteArray, off: Int, len: Int): Int {
        val n = minOf(len, step)
        check(n > 0 && consumed + n <= maximum)
        out.fill(32, off, off + n)
        if (consumed == 0) out[off] = '{'.code.toByte()
        consumed += n
        return n
    }
}

fun main() {
    val pic = LocalDocumentKind.PICTURE
    val theme = LocalDocumentKind.THEME
    val binary = "application/octet-stream"
    check(pic.limit == 25 * 1024 * 1024 && theme.limit == 28 * 1024 * 1024)
    check(LocalDocumentKind.parse("picture") == pic && LocalDocumentKind.parse("theme") == theme)
    check(LocalDocumentKind.parse("file") == null)
    check(LocalDocumentKind.entries.all { LocalDocumentKind.parse(it.name.lowercase()) == it })
    val config = LocalDocumentKind.CONFIG
    val routing = LocalDocumentKind.ROUTING
    val backup = LocalDocumentKind.BACKUP
    val settings = LocalDocumentKind.SETTINGS
    val selectors = LocalDocumentKind.SELECTORS
    val qr = LocalDocumentKind.QR
    check(config.limit == 5 * 1024 * 1024 && qr.limit == 16 * 1024 * 1024)
    check(routing.limit == 2 * 1024 * 1024 && selectors.limit == 1024 * 1024)
    check(settings.limit == 8192 && backup.limit == 32 * 1024 * 1024)
    check(backup.matches(binary, "PVPNASS".toByteArray()))
    check(!backup.matches(binary, "OTHER".toByteArray()))
    check(!backup.matches("text/plain", "PVPNASS".toByteArray()))
    check(config.matches(binary, "[Interface]\n".toByteArray()))
    val zip = byteArrayOf(80, 75, 3, 4)
    val profiles = "PVNODES".toByteArray() + byteArrayOf(1)
    for (type in listOf(binary, "application/zip", "application/x-zip-compressed")) {
        check(config.matches(type, zip))
        check(!routing.matches(type, zip))
        check(!backup.matches(type, zip))
    }
    check(!config.matches("application/zip", "{}".toByteArray()))
    check(!config.matches("text/plain", zip))
    check(config.matches(binary, profiles))
    check(config.matches("application/x-pvpnass-nodes", profiles))
    check(!config.matches("application/x-pvpnass-nodes", zip))
    check(!config.matches("text/plain", profiles))
    check(!backup.matches(binary, profiles))
    check(!routing.matches(binary, profiles))
    check(!config.matches(binary, "PVPNASS".toByteArray() + byteArrayOf(1)))
    check(config.matches("text/plain", byteArrayOf(-1,-2,91,0)))
    check(!config.matches(binary, byteArrayOf(0,0,0)))
    check(routing.matches("application/json", "{}".toByteArray()))
    check(routing.matches("text/plain", "cHVibGlj".toByteArray()))
    check(routing.matches("text/csv", "test.chat,test.mail".toByteArray()))
    check(!routing.matches("text/csv", byteArrayOf(0, 0)))
    check(!config.matches("text/csv", "test.chat,test.mail".toByteArray()))
    check(!routing.matches(binary, byteArrayOf(1,2,3)))
    check(settings.matches(binary, "{}".toByteArray()))
    check(!settings.matches(binary, "[]".toByteArray()))
    check(selectors.matches("application/json", "{}".toByteArray()))
    check(qr.matches("image/bmp", "BM".toByteArray()))
    check(!qr.matches(binary, "GIF89a".toByteArray()))
    check(!qr.matches(binary, "....ftyp".toByteArray()))
    val samples = listOf(
        "image/png" to byteArrayOf(-119, 80, 78, 71, 13, 10, 26, 10),
        "image/jpeg" to byteArrayOf(-1, -40, -1, 0),
        "image/gif" to "GIF89a".toByteArray(),
        "image/webp" to "RIFF....WEBP".toByteArray(),
        "application/x-tgsticker" to byteArrayOf(31, -117, 8),
        "video/webm" to byteArrayOf(26, 69, -33, -93),
        "video/mp4" to "....ftyp".toByteArray(),
    )
    for ((mime, data) in samples) {
        check(mime in pic.types() && pic.matches(mime, data) && pic.matches(binary, data))
        check(!theme.matches(binary, data))
        check(!pic.matches("text/plain", data))
        for ((other, _) in samples) if (other != mime) check(!pic.matches(other, data))
        val reader = LocalDocumentReader(pic, binary, data.inputStream(), -1)
        check(reader.read { false }.contentEquals(data))
        check(reader.read { false }.isEmpty())
    }
    val json = "\uFEFF \r\n\t{}".toByteArray()
    check(theme.matches("application/json", json) && theme.matches(binary, json))
    check(!pic.matches(binary, json) && !theme.matches("text/html", json))
    check(!theme.matches(binary, "not json".toByteArray()))
    val tooLarge = Generated(0, 0)
    check(runCatching {
        LocalDocumentReader(theme, binary, tooLarge, theme.limit + 1L)
    }.exceptionOrNull() is LocalDocumentTooLarge)
    check(tooLarge.consumed == 0)
    for (known in listOf(false, true)) {
        val stream = Generated(theme.limit, 4095)
        val reader = LocalDocumentReader(theme, binary, stream, if (known) theme.limit.toLong() else -1)
        var total = 0
        val result = runCatching {
            while (true) {
                val part = reader.read { false }
                if (part.isEmpty()) break
                check(part.size <= LocalDocumentReader.CHUNK)
                total += part.size
            }
        }
        check(stream.consumed == theme.limit)
        if (known) check(result.isSuccess && total == theme.limit)
        else check(result.exceptionOrNull() is LocalDocumentTooLarge)
    }
    val slow = Generated(2, 1)
    val cancelled = LocalDocumentReader(theme, binary, slow, -1)
    check(runCatching { cancelled.read { slow.consumed >= 1 } }.isFailure && slow.consumed == 1)
    val truncated = LocalDocumentReader(theme, binary, json.inputStream(), 100)
    check(runCatching { truncated.read { false } }.isFailure)
    println("Android document MIME, bounded reads, stream cancellation and size limits OK")
}
