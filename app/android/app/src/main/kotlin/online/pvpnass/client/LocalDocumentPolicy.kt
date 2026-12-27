package online.pvpnass.client

import java.io.InputStream

internal class LocalDocumentTooLarge : Exception()

internal enum class LocalDocumentKind(val limit: Int) {
    PICTURE(25 * 1024 * 1024),
    THEME(28 * 1024 * 1024),
    BACKUP(32 * 1024 * 1024),
    CONFIG(5 * 1024 * 1024),
    QR(16 * 1024 * 1024),
    SELECTORS(1024 * 1024),
    ROUTING(2 * 1024 * 1024),
    SETTINGS(8192);

    private val allowed: Set<String> get() = when (this) {
        PICTURE -> pictures
        BACKUP -> backups
        QR -> qr
        CONFIG -> documents + archives + profiles
        ROUTING -> documents + "text/csv"
        THEME, SELECTORS, SETTINGS -> json
    }

    fun types(): Array<String> = (allowed + generic).toTypedArray()

    fun accepts(type: String) = type in generic || type in allowed

    // У TGS, WebM и пакетов тем часто нет сопоставления MIME по расширению.
    // Для них всё равно проверяем сигнатуру, затем в Dart проверяется формат
    // целиком, как для обычной загрузки из редактора.
    fun matches(type: String, data: ByteArray): Boolean {
        if (!accepts(type) || data.isEmpty()) return false
        fun signature(vararg bytes: Int) = bytes.size <= data.size &&
            bytes.indices.all { (data[it].toInt() and 255) == bytes[it] }
        fun tag(text: String, offset: Int = 0) = data.size >= offset + text.length &&
            text.indices.all { text[it].code == data[it + offset].toInt() }
        if (this == BACKUP) return tag("PVPNASS")
        if (this == CONFIG) {
            // Сигнатура только для выбора обработчика в Dart. Ни одно
            // имя из ZIP не передаётся в файловую систему Android.
            if (signature(80, 75, 3, 4)) return type in generic || type in archives
            if (tag("PVNODES") && data.size >= 8 && data[7].toInt() == 1) {
                return type in generic || type in profiles
            }
            if (type in archives || type in profiles) return false
        }
        if (this == CONFIG || this == ROUTING) {
            // Ссылки, списки, JSON, base64 и текстовые .conf. Полную проверку
            // кодировки и структуры выполняет существующий импорт в Dart.
            if (this == CONFIG && (signature(255, 254) || signature(254, 255))) return true
            return data.none { it.toInt() in 0..31 && it.toInt() !in whitespace }
        }
        if (this == THEME || this == SELECTORS || this == SETTINGS) {
            var start = if (signature(0xef, 0xbb, 0xbf)) 3 else 0
            while (start < data.size && data[start].toInt() in whitespace) start++
            return start < data.size && data[start].toInt() == '{'.code
        }
        val expected = when {
            signature(137, 80, 78, 71, 13, 10, 26, 10) -> png
            signature(255, 216, 255) -> jpeg
            this == QR && tag("BM") -> bmp
            tag("GIF89a") || tag("GIF87a") -> gif
            tag("RIFF") && tag("WEBP", 8) -> webp
            signature(31, 139, 8) -> tgs
            signature(26, 69, 223, 163) -> webm
            tag("ftyp", 4) -> mp4
            else -> return false
        }
        return expected.any { it in allowed } && (type in generic || type in expected)
    }

    companion object {
        private val whitespace = setOf(9, 10, 13, 32)
        private val generic = setOf("application/octet-stream", "binary/octet-stream")
        private val json = setOf("application/json", "text/plain", "text/json")
        private val backups = setOf("application/x-pvpnass", "application/x-pvpnass-backup")
        private val archives = setOf("application/zip", "application/x-zip-compressed")
        private val profiles = setOf("application/x-pvpnass-nodes")
        private val documents = json + setOf(
            "text/x-config", "text/x-ini", "text/uri-list", "application/internet-shortcut",
            "application/x-config", "application/x-wireguard", "application/x-wireguard-profile",
            "text/x-url", "application/x-ini", "application/x-conf", "text/x-conf"
        )
        private val png = setOf("image/png", "image/x-png")
        private val jpeg = setOf("image/jpeg", "image/jpg", "image/pjpeg")
        private val bmp = setOf("image/bmp", "image/x-bmp", "image/x-ms-bmp")
        private val gif = setOf("image/gif")
        private val webp = setOf("image/webp")
        private val tgs = setOf("application/x-tgsticker", "application/x-tgs", "application/gzip", "application/x-gzip")
        private val webm = setOf("video/webm", "video/x-matroska", "application/webm")
        private val mp4 = setOf("video/mp4", "video/quicktime", "application/mp4")
        private val pictures = png + jpeg + gif + webp + tgs + webm + mp4
        private val qr = png + jpeg + webp + bmp
        fun parse(type: String?): LocalDocumentKind? = when (type) {
            "picture" -> PICTURE
            "theme" -> THEME
            "backup" -> BACKUP
            "config" -> CONFIG
            "qr" -> QR
            "selectors" -> SELECTORS
            "routing" -> ROUTING
            "settings" -> SETTINGS
            else -> null
        }
    }
}

/** У документа один поток, один читатель, один запрос на очередную порцию.
 * Не загружаем исходник целиком в Java и не создаём временный файл. */
internal class LocalDocumentReader(
    private val kind: LocalDocumentKind,
    private val mime: String,
    private val input: InputStream,
    val size: Long,
) {
    init {
        require(kind.accepts(mime) && (size == -1L || size > 0L))
        if (size > kind.limit) throw LocalDocumentTooLarge()
    }
    private var offset = 0
    private var eof = false

    fun read(cancelled: () -> Boolean): ByteArray {
        check(!cancelled())
        if (eof || offset.toLong() == size) return ByteArray(0)
        val expected = if (size == -1L) kind.limit else size.toInt()
        val bytes = ByteArray(minOf(CHUNK, expected - offset))
        var pos = 0
        while (pos < bytes.size) {
            check(!cancelled())
            val n = input.read(bytes, pos, bytes.size - pos)
            if (n < 0) {
                require(size == -1L)
                eof = true
                break
            }
            require(n > 0)
            pos += n
        }
        check(!cancelled())
        // Без объявленной длины ровно на границе лимита не можем доказать
        // окончание потока, не запросив лишний байт. Не принимаем обрезок.
        if (size == -1L && offset + pos == kind.limit) throw LocalDocumentTooLarge()
        val part = if (pos == bytes.size) bytes else bytes.copyOf(pos)
        if (offset == 0) require(kind.matches(mime, part))
        offset += pos
        return part
    }

    companion object { const val CHUNK = 256 * 1024 }
}
