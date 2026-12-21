package online.pvpnass.client

import java.io.InputStream
import java.io.OutputStream

// Разрешён один обычный адрес узла в частной IPv4-подсети Wi-Fi или точки доступа.
// Строка не попадает в DNS, даже если пользователь ввёл имя сайта.
internal object SharePolicy {
    const val durationMs = 15 * 60_000L
    private val login = Regex("[a-zA-Z0-9._-]{3,48}")
    private val passcode = Regex("[!-~]{12,96}")

    // У каждого открытого входа должна быть собственная проверенная пара.
    // Данные отключённого порта не показываем и не используем как резерв.
    fun authenticated(access: Map<String, Any>): Boolean {
        fun valid(port: String, user: String, password: String): Boolean {
            if (port !in access) return user !in access && password !in access
            return (access[port] as? Int ?: return false) in 1024..65535 &&
                login.matches(access[user] as? String ?: return false) &&
                passcode.matches(access[password] as? String ?: return false)
        }
        return access["socksPort"] != access["httpPort"] &&
            valid("socksPort", "user", "password") &&
            valid("httpPort", "httpUser", "httpPassword")
    }

    // До Android 16 нет открытого callback со списком интерфейсов раздачи.
    // Имени недостаточно. Дополнительно обязательны введённый адрес шлюза
    // и отсутствие интерфейса в списке входящих подключений телефона.
    private val accessPoint = Regex("(?:ap|softap|swlan|wlan|wifiap|br_ap|br_softap)[0-9]{1,2}")
    fun hotspotCandidate(iface: String, mobile: Boolean, upstream: Set<String>, sdk: Int): Boolean {
        if (iface.isEmpty() || iface in upstream) return false
        if (sdk >= 36) return true // только с проверкой через TetheringManager
        if (!accessPoint.matches(iface)) return false
        // Старые прошивки нередко переиспользуют wlan0 после выключения
        // Wi-Fi. Не разрешаем его как второй интерфейс в режиме репитера.
        return mobile || !iface.startsWith("wlan")
    }

    fun privateHost(ip: String): Boolean = (ipv4(ip)?.let(::privateBits) ?: 0) != 0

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

    // Вся подсеть должна лежать внутри одного частного диапазона.
    private fun hostMask(ip: Long, prefix: Int): Long? {
        val bits = privateBits(ip)
        if (bits == 0 || prefix !in bits..30) return null
        val mask = (1L shl (32 - prefix)) - 1
        val local = ip and mask
        return mask.takeIf { local != 0L && local != mask }
    }

    fun usableHost(host: String, prefix: Int) = ipv4(host)?.let { hostMask(it, prefix) } != null

    fun allowed(host: String, prefix: Int, peer: String): Boolean {
        val ip = ipv4(host) ?: return false
        val target = ipv4(peer) ?: return false
        val mask = hostMask(ip, prefix) ?: return false
        if (ip == target) return false
        if ((ip and mask.inv()) != (target and mask.inv())) return false
        val device = target and mask
        return device != 0L && device != mask
    }
}
