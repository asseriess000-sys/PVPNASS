package online.pvpnass.client

import okhttp3.Dns
import okhttp3.HttpUrl.Companion.toHttpUrlOrNull
import okhttp3.Request
import okhttp3.Response
import java.io.IOException
import java.net.InetAddress
import java.net.UnknownHostException
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

/** Один подтверждённый адрес, одна попытка. У клиента нет заголовков
 * подписки, авторизации, кэша, прокси, cookies, переходов или повторов. */
internal object RoutingHttp {
    private val label = Regex("[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?")
    private val segment = Regex("[a-zA-Z0-9_.~-]{1,255}")
    private val forbidden = setOf("localhost", "local", "lan", "localdomain", "internal",
        "onion", "home", "arpa", "corp")

    fun permits(state: Map<String, Any?>, epoch: Long, alwaysOn: Boolean?,
                serviceIdle: Boolean, visible: Boolean, background: Boolean) =
        state["phase"] == "disconnected" && state["error"] == null &&
            state["stopEpoch"] == epoch && state["alwaysOn"] != true &&
            alwaysOn != true && serviceIdle && visible != background

    fun request(raw: String, host: String, packages: Boolean): Request {
        require(raw.length in 1..2048 && host.length in 1..253)
        val parts = host.split('.')
        require(parts.size >= 2 && parts.all { label.matches(it) && !it.startsWith("xn--") } &&
            Regex("[a-z]{2,63}").matches(parts.last()) && parts.last() !in forbidden)
        val url = requireNotNull(raw.toHttpUrlOrNull())
        require(url.toString() == raw && url.scheme == "https" && url.host == host &&
            url.port == 443 && url.username.isEmpty() && url.password.isEmpty() &&
            url.query == null && url.fragment == null && url.encodedPathSegments.all {
                segment.matches(it) && it != "." && it != ".."
            })
        val extension = url.encodedPathSegments.last().substringAfterLast('.', "").lowercase()
        require(extension in if (packages) setOf("csv", "txt") else setOf("json", "deeplink"))
        return Request.Builder().url(url).get()
            .header("Accept", if (packages) "text/csv, text/plain" else "application/json, text/plain")
            .header("Accept-Encoding", "identity")
            .header("Connection", "close")
            .build()
    }

    /** Проверяем весь ответ резолвера, а для одного соединения берём
     * только первый публичный IPv4. Никакого повторного разрешения имени. */
    fun destination(addresses: List<InetAddress>): List<InetAddress> {
        if (addresses.isEmpty() || !addresses.all { address ->
                if (!SubscriptionHttp.publicIp(address)) return@all false
                val b = address.address
                b.size != 4 || (b[0].toInt() and 255) != 192 ||
                    ((b[1].toInt() and 255) to (b[2].toInt() and 255)) !in
                    setOf(31 to 196, 52 to 193, 175 to 48)
            }) throw UnknownHostException()
        val first = addresses.firstOrNull { it.address.size == 4 } ?: throw UnknownHostException()
        return listOf(first)
    }

    fun client(valid: () -> Boolean) = SubscriptionHttp.client().newBuilder()
        .callTimeout(20, TimeUnit.SECONDS)
        .dns(object : Dns {
            override fun lookup(hostname: String): List<InetAddress> {
                if (!valid()) throw UnknownHostException()
                val addresses = destination(Dns.SYSTEM.lookup(hostname))
                if (!valid()) throw UnknownHostException()
                return addresses
            }
        })
        .apply {
            val issued = AtomicBoolean()
            addNetworkInterceptor { chain ->
                if (!valid() || !issued.compareAndSet(false, true)) throw IOException()
                chain.proceed(chain.request())
            }
        }
        .build()

    fun body(response: Response, packages: Boolean, valid: () -> Boolean): ByteArray =
        response.use {
            val limit = if (packages) 64 * 1024 else 1024 * 1024
            require(valid() && it.code == 200)
            for (name in listOf("Content-Length", "Content-Type", "Content-Encoding")) {
                require(it.headers(name).size <= 1)
            }
            val length = it.header("Content-Length")?.let { raw ->
                requireNotNull(raw.toIntOrNull()).also { n -> require(n in 0..limit) }
            }
            require((it.header("Content-Encoding") ?: "identity").equals("identity", true))
            val type = it.header("Content-Type")?.substringBefore(';')?.trim()?.lowercase()
            require(type == null || type == "text/plain" || type == "application/octet-stream" ||
                if (packages) type == "text/csv" else type == "application/json" || type == "text/json")
            val result = checkNotNull(SubscriptionHttp.limitWireBody(it, limit).body).bytes()
            require(valid() && result.size <= limit && (length == null || result.size == length))
            result
        }
}
