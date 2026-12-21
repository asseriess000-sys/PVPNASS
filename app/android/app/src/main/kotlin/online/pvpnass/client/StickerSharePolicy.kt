package online.pvpnass.client

import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.net.URI
import java.util.zip.GZIPInputStream

/** Один ожидающий предмет. Результат более раннего чтения не должен
 * заменить новую отправку или вернуться после ухода приложения в фон.
 * Все операции выполняются в главном потоке Android. */
internal class StickerSlot {
    private var generation = 0L
    private var item: Map<String, Any>? = null

    fun clear(): Long {
        item = null
        return ++generation
    }

    fun offer(task: Long, value: Map<String, Any>): Boolean {
        if (task != generation) return false
        generation++
        item = value
        return true
    }

    // Ранний take от Flutter при холодном запуске не отменяет чтение.
    fun take(): Map<String, Any>? = item.also { item = null }
}

/** ACTION_SEND не считается подтверждением импорта. Проверяем формат
 * и размер до передачи в интерфейс. Не извлекаем имена файлов и пути. */
internal object StickerSharePolicy {
    const val LIMIT = 2 * 1024 * 1024
    const val TEXT = "text/plain"
    const val PNG = "image/png"
    const val WEBP = "image/webp"
    const val TGS = "application/x-tgsticker"
    const val WEBM = "video/webm"
    val types = setOf(PNG, WEBP, TGS, WEBM)
    // Как и в редакторе, разрешаем только полную ссылку Telegram.
    // Простое имя набора допустимо в ручном поле, но не через ACTION_SEND.
    private val pack = Regex(
        """(?i)(?:(?:https://)?(?:t\.me|telegram\.me)/(addstickers|addemoji)/|tg://(addstickers|addemoji)\?set=)([a-z0-9_]{1,64})/?"""
    )

    fun link(raw: CharSequence?): String? {
        if (raw == null || raw.length !in 1..160) return null
        val groups = pack.matchEntire(raw.toString().trim())?.groupValues ?: return null
        val action = groups[1].ifEmpty { groups[2] }.lowercase()
        return "https://t.me/$action/${groups[3]}"
    }

    fun provider(raw: String, own: String): String? {
        if (raw.length !in 1..4096) return null
        val uri = runCatching { URI(raw) }.getOrNull() ?: return null
        val authority = uri.rawAuthority ?: return null
        if (uri.scheme != "content" || uri.rawPath.isNullOrEmpty() || uri.rawFragment != null ||
            !authority.matches(Regex("[a-zA-Z0-9._-]{1,255}")) ||
            authority.equals(own, true) || authority.startsWith("$own.", true)) return null
        return authority
    }

    // У потока может отсутствовать размер, а размер у провайдера может
    // оказаться меньше фактического. Проверяем ещё и прочитанный объём.
    fun bounded(input: InputStream): ByteArray? {
        val output = ByteArrayOutputStream()
        val chunk = ByteArray(16 * 1024)
        while (true) {
            val n = input.read(chunk, 0, minOf(chunk.size, LIMIT + 1 - output.size()))
            if (n < 0) break
            if (n == 0 || output.size() + n > LIMIT) return null
            output.write(chunk, 0, n)
        }
        return if (output.size() == 0) null else output.toByteArray()
    }

    private fun ByteArray.at(pos: Int, vararg signature: Int): Boolean =
        pos >= 0 && pos + signature.size <= size &&
            signature.indices.all { this[pos + it].toInt() and 255 == signature[it] }

    private fun ByteArray.ascii(pos: Int, token: String): Boolean =
        pos >= 0 && pos + token.length <= size &&
            token.indices.all { this[pos + it].toInt() == token[it].code }

    fun matches(type: String, bytes: ByteArray): Boolean {
        if (bytes.size !in 1..LIMIT) return false
        return when (type) {
            PNG -> bytes.at(0, 137, 80, 78, 71, 13, 10, 26, 10) &&
                bytes.ascii(12, "IHDR") && bytes.ascii(bytes.size - 8, "IEND")
            WEBP -> bytes.at(4, (bytes.size - 8) and 255, ((bytes.size - 8) ushr 8) and 255,
                (bytes.size - 8) ushr 16, 0) && bytes.ascii(0, "RIFF") &&
                bytes.ascii(8, "WEBP") && bytes.ascii(12, "VP8")
            // Стикеры Telegram — WebM с VP9. Сверяем тип контейнера EBML
            // и идентификатор кодека в заголовке без запуска проигрывателя.
            WEBM -> bytes.at(0, 0x1a, 0x45, 0xdf, 0xa3) &&
                (5 until minOf(bytes.size, 256)).any {
                    bytes.at(it, 0x42, 0x82, 0x84) && bytes.ascii(it + 3, "webm")
                } && (12 until minOf(bytes.size, 32768)).any {
                    bytes.ascii(it, "V_VP9")
                }
            TGS -> bytes.at(0, 0x1f, 0x8b, 8)
            else -> false
        }
    }

    fun tgsDocument(bytes: ByteArray): ByteArray? {
        if (!matches(TGS, bytes)) return null
        return runCatching { GZIPInputStream(ByteArrayInputStream(bytes)).use(::bounded) }.getOrNull()
    }
}
