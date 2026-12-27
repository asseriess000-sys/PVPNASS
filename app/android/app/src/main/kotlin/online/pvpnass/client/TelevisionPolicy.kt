package online.pvpnass.client

import java.net.InetAddress
import java.net.URI

internal data class TelevisionRoute(
    val generation: Long, val session: Long, val stop: Long, val node: Long,
)

internal object TelevisionPolicy {
    const val lifetime = 120_000L
    const val timeout = 15_000L
    const val maxParameters = 2048
    const val maxSealed = 64 * 1024
    private val requestId = Regex("[0-9a-f]{32}")
    private val alphabet = Regex("[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}")
    private val unsafe = Regex("%(?:[01][0-9a-f]|7f|5c)", RegexOption.IGNORE_CASE)
    private val suffix = Regex("[a-z]{2,63}")
    private val privateSuffixes = setOf("localhost", "local", "lan", "localdomain",
        "internal", "onion", "home", "arpa", "corp")

    fun id(value: String) = requestId.matches(value)
    fun code(value: String) = alphabet.matches(value)

    // Имя панели не разрешаем в IP. Ссылку загружает телевизор, а телефон
    // передаёт только шифротекст. Числовым адресам применяем фильтр подписок.
    fun link(raw: String, publicIp: (InetAddress) -> Boolean): Boolean {
        if (raw.length !in 1..8192 || !raw.startsWith("https://") ||
            raw.any { it <= ' ' || it == '\\' || it == '#' || it.code == 127 } ||
            unsafe.containsMatchIn(raw) || raw.toByteArray().size > 8192) return false
        val uri = runCatching { URI(raw) }.getOrNull() ?: return false
        val host = uri.host?.lowercase() ?: return false
        if (uri.rawUserInfo != null || uri.rawAuthority.endsWith(':') ||
            uri.query?.contains("fallback-url", ignoreCase = true) == true ||
            uri.port != -1 && (uri.port !in 1..65535 ||
                uri.rawAuthority.substringAfterLast(':') != uri.port.toString())) return false
        if (host.startsWith('[')) {
            // URI уже проверил синтаксис IPv6. Квалификатор интерфейса
            // недопустим. В getByName поступает только числовой литерал.
            if ('%' in host || ':' !in host) return false
            val address = runCatching { InetAddress.getByName(host) }.getOrNull() ?: return false
            return publicIp(address)
        }
        val labels = host.split('.')
        if (host.length > 253 || labels.size < 2 || labels.any { it.length !in 1..63 }) return false
        if (host.all { it in '0'..'9' || it == '.' }) {
            if (labels.size != 4) return false
            val bytes = ByteArray(4)
            for ((i, part) in labels.withIndex()) {
                val n = part.toIntOrNull() ?: return false
                if (n !in 0..255 || n.toString() != part) return false
                bytes[i] = n.toByte()
            }
            return publicIp(InetAddress.getByAddress(bytes))
        }
        return suffix.matches(labels.last()) && labels.last() !in privateSuffixes
    }

    // Когда служба не работает, нет достоверного снимка системной защиты.
    // Для этой операции допускаем только действующий экземпляр Xray.
    fun route(state: Map<String, Any?>, stop: Long, generation: Long, xray: Boolean): TelevisionRoute? {
        val session = state["sessionSeq"] as? Long ?: return null
        val node = state["node"] as? Long ?: return null
        if (!xray || state["phase"] != "connected" || state["error"] != null ||
            session <= 0 || node <= 0 || stop < 0 || state["stopEpoch"] != stop) return null
        return TelevisionRoute(generation, session, stop, node)
    }

    fun status(http: Int, post: Boolean, destroyed: Boolean = false): String = when {
        http == 204 && post -> "accepted"
        http == 404 || http == 429 && destroyed -> "expired"
        http == 409 && post -> "used"
        http == 429 -> "limited"
        http == 400 || http == 413 -> "invalid"
        post -> "unknown"
        else -> "failed"
    }
}

/** Потеря ответа после начала отправки не доказывает, что релей её
 * отклонил. Другая попытка требует нового кода и нового подтверждения. */
internal class TelevisionPermit(val route: TelevisionRoute, private val start: Long) {
    private enum class Phase { FETCHING, READY, CLAIMED, POSTED, CLOSED }
    private var phase = Phase.FETCHING
    private var deadline = start + TelevisionPolicy.timeout

    @Synchronized
    fun problem(now: Long, current: TelevisionRoute?): String? {
        val reason = when {
            phase == Phase.CLOSED -> "cancelled"
            now < start || now - start >= TelevisionPolicy.lifetime -> "expired"
            route != current -> "changed"
            phase != Phase.READY && now >= deadline -> "failed"
            else -> return null
        }
        return if (phase == Phase.POSTED) "unknown" else reason
    }

    @Synchronized
    fun ready(now: Long, current: TelevisionRoute?): Boolean {
        if (phase != Phase.FETCHING || problem(now, current) != null) return false
        phase = Phase.READY
        return true
    }

    @Synchronized
    fun claim(now: Long, current: TelevisionRoute?): Boolean {
        if (phase != Phase.READY || problem(now, current) != null) return false
        phase = Phase.CLAIMED
        deadline = now + TelevisionPolicy.timeout
        return true
    }

    @Synchronized
    fun dispatch(now: Long, current: TelevisionRoute?): Boolean {
        if (phase != Phase.CLAIMED || problem(now, current) != null) return false
        phase = Phase.POSTED
        return true
    }

    @Synchronized
    fun close(reason: String, reply: Boolean = false): String {
        val uncertain = phase == Phase.POSTED && !reply
        phase = Phase.CLOSED
        return if (uncertain) "unknown" else reason
    }
}
