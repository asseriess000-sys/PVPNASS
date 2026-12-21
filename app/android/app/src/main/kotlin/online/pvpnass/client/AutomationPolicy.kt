package online.pvpnass.client

import java.security.MessageDigest
import javax.crypto.Mac
import javax.crypto.SecretKey

/** У каждой команды своя подпись. Скопированная команда подключения
 * не даёт права на отключение даже при подмене адреса. */
internal object AutomationPolicy {
    private val start = setOf("connect_without_ui", "open_without_ui")
    private val stop = setOf("disconnect_without_ui", "close_without_ui")
    private const val toggle = "toggle_without_ui"
    private val actions = start + stop + toggle
    private const val scheme = "pvpnass://"
    private const val hex = "0123456789abcdef"
    private const val tokenChars = 64
    private val addressLengths = actions.map { scheme.length + it.length }.toSet()

    fun command(op: String, key: SecretKey): String {
        require(op in actions)
        val address = scheme + op
        val mac = Mac.getInstance("HmacSHA256").apply { init(key) }
        return buildString {
            append(address).append('#')
            for (byte in mac.doFinal(address.toByteArray(Charsets.US_ASCII))) {
                append(hex[(byte.toInt() ushr 4) and 15]).append(hex[byte.toInt() and 15])
            }
        }
    }

    fun verify(raw: String?, enabled: Boolean, key: () -> SecretKey?): String? {
        if (!enabled || raw == null || !raw.startsWith(scheme)) return null
        val split = raw.length - tokenChars - 1
        if (split !in addressLengths || raw[split] != '#') return null
        val op = raw.substring(scheme.length, split)
        if (op !in actions || raw.substring(split + 1).any { it !in hex }) return null
        val expected = command(op, key() ?: return null)
        return op.takeIf { MessageDigest.isEqual(raw.toByteArray(), expected.toByteArray()) }
    }

    fun action(op: String, phase: String?, proxy: Boolean, permitted: Boolean,
               reusable: Boolean, protected: Boolean): String? {
        if (!permitted || proxy) return null
        return when (phase) {
            "connected" -> if (!protected && (op in stop || op == toggle)) "stop" else null
            "disconnected", "error" -> if (reusable && (op in start || op == toggle)) "restore" else null
            else -> null
        }
    }
}
