package online.pvpnass.client

import java.io.InputStream
import java.io.OutputStream

// Разрешён один обычный адрес узла в частной IPv4-подсети активного Wi-Fi.
// Строка не попадает в DNS, даже если пользователь ввёл имя сайта.
internal object SharePolicy {
    const val durationMs = 15 * 60_000L

    // Поток может дождаться очередных байтов уже после сна телефона.
    // Повторная проверка перед записью не пропускает даже первый такой блок.
    fun forward(input: InputStream, output: OutputStream, valid: () -> Boolean): Boolean {
        val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
        while (valid()) {
            val size = input.read(buffer)
            if (size < 0) return true
            if (!valid()) return false
            output.write(buffer, 0, size)
        }
        return false
    }

    private fun ipv4(text: String): Long? {
        val parts = text.split('.')
        if (parts.size != 4) return null
        var n = 0L
        for (part in parts) {
            if (part.length !in 1..3) return null
            val v = part.toIntOrNull() ?: return null
            if (v !in 0..255 || v.toString() != part) return null
            n = n * 256 + v
        }
        return n
    }

    private fun privateBits(ip: Long): Int = when {
        ip shr 24 == 10L -> 8
        ip shr 20 == 0xac1L -> 12
        ip shr 16 == 0xc0a8L -> 16
        else -> 0
    }

    fun allowed(host: String, prefix: Int, peer: String): Boolean {
        val ip = ipv4(host) ?: return false
        val target = ipv4(peer) ?: return false
        val bits = privateBits(ip)
        if (bits == 0 || prefix !in bits..30 || ip == target) return false
        val mask = (1L shl (32 - prefix)) - 1
        if ((ip and mask.inv()) != (target and mask.inv())) return false
        val device = target and mask
        return device != 0L && device != mask
    }
}
