package online.pvpnass.client

import okhttp3.Authenticator
import okhttp3.Call
import okhttp3.CookieJar
import okhttp3.Dns
import okhttp3.HttpUrl.Companion.toHttpUrlOrNull
import okhttp3.OkHttpClient
import okhttp3.Protocol
import okhttp3.Request
import okhttp3.Response
import okhttp3.ResponseBody.Companion.asResponseBody
import okio.Buffer
import okio.ForwardingSource
import okio.buffer
import java.io.IOException
import java.io.InterruptedIOException
import java.net.InetAddress
import java.net.Proxy
import java.net.UnknownHostException
import java.net.UnknownServiceException
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import javax.net.ssl.SSLException

internal enum class SubscriptionPath {
    DIRECT, LOOPBACK, XRAY;

    fun permitsResponse(status: Int) = this != LOOPBACK || status !in setOf(301, 302, 303, 307, 308)
}

/** У разрешения на загрузку нет пути, токена или имени пользователя. */
internal data class SubscriptionOrigin(val scheme: String, val host: String, val port: Int) {
    init {
        require(scheme == "http" || scheme == "https")
        require(host.isNotEmpty() && port in 1..65535)
    }

    val literalLoopback get() = host == "::1" || (host.startsWith("127.") &&
        host.split('.').let { parts -> parts.size == 4 && parts.all {
            val n = it.toIntOrNull()
            n != null && n in 0..255 && n.toString() == it
        } })

    fun select(phase: Any?, tunnel: Boolean, idle: Boolean, background: Boolean = false,
               error: Any? = null): SubscriptionPath? =
        when {
            scheme == "http" && host != "127.0.0.1" && host != "::1" -> null
            // Отказ в запросе разрешения до запуска службы безопасен
            // только при подтверждённом простое. Отзыв разрешения сюда не входит.
            idle && !tunnel && ((phase == "disconnected" && error == null) ||
                (phase == "error" && error == "permissionDenied")) ->
                if (literalLoopback) SubscriptionPath.LOOPBACK else SubscriptionPath.DIRECT
            phase != "connected" || error != null || !tunnel || background -> null
            literalLoopback -> SubscriptionPath.LOOPBACK
            scheme == "https" -> SubscriptionPath.XRAY
            else -> null
        }

    // У другого получателя нет права на пользовательский User-Agent,
    // идентификатор устройства или ETag первой панели. Порт тоже часть origin.
    fun permits(path: SubscriptionPath, target: SubscriptionOrigin, backup: Boolean,
                headers: Map<String, String>): Boolean {
        if (target == this) return !backup
        if (path == SubscriptionPath.LOOPBACK || target.literalLoopback || target.scheme != "https" ||
            headers.keys != setOf("accept", "user-agent") || headers["accept"] != "*/*") return false
        val ua = headers["user-agent"] ?: return false
        if (!target.publicDomain()) return false
        if (backup) return path == SubscriptionPath.DIRECT && scheme == "https" &&
            publicDomain() && target.port == 443 && host != target.host && ua == "PVPNASS/1 (Android)"
        return Regex("""PVPNASS/[0-9][A-Za-z0-9+.\-]{0,63} \(Android\)""").matches(ua)
    }

    private fun publicDomain(): Boolean {
        val parts = host.split('.')
        return host.length <= 253 && parts.size > 1 && parts.all {
            Regex("[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?").matches(it)
        } && Regex("[a-z]{2,63}").matches(parts.last()) &&
            parts.last() !in setOf("localhost", "local", "lan", "localdomain", "internal",
                "onion", "home", "arpa", "corp")
    }

    companion object {
        fun from(args: Map<*, *>) = SubscriptionOrigin(
            requireNotNull(args["scheme"] as? String), requireNotNull(args["host"] as? String),
            requireNotNull(args["port"] as? Int))
    }
}

/** У этого клиента нет собственного списка сертификатов или хранилища
 * cookies. За повторы, переходы и отправку HWID отвечает SubscriptionClient. */
internal object SubscriptionHttp {
    const val MAX_BYTES = 10 * 1024 * 1024
    private val requestFields = setOf("accept", "user-agent", "x-hwid", "x-device-os",
        "x-ver-os", "x-device-model", "if-none-match")
    // Такой же набор выдаёт SubscriptionRequest.Headers в Xray. Длину
    // прямого ответа определяем по телу после прозрачной распаковки.
    val responseFields = setOf(
        "content-type", "content-disposition", "location", "etag", "encrypt-tag",
        "x-hwid-active", "x-hwid-not-supported", "x-hwid-max-devices-reached", "x-hwid-limit",
        "profile-title", "profile-description", "profile-update-interval", "profile-web-page-url",
        "subscription-name", "subscription-userinfo", "subscription-refill-date", "homepage",
        "announce", "announce-url", "support-url", "support-email", "sort-order", "routing", "autorouting",
        "hide-check", "hide-url", "dont-use-filter", "fallback-url",
        "expiry-banner-text", "expiry-banner-button-text", "expiry-banner-button-url",
        "expiry-banner-url", "expiry-banner-bg-color", "banner-text", "banner-button-text",
        "banner-button-url", "banner-url", "banner-bg-color", "sub-info-text", "sub-info-button-text",
        "sub-info-button-link", "sub-info-color", "sub-expire", "sub-expire-button-link",
    )
    private val entityTag = Regex("^(?:W/)?\"[\\x21\\x23-\\x7e]{1,256}\"$")

    // Другой домен получает отдельный пул. Адреса, которые проверил DNS,
    // использует сам OkHttp без повторного разрешения перед соединением.
    fun client(compatibility: Boolean = true, publicOnly: Boolean = false) = OkHttpClient.Builder()
        .proxy(Proxy.NO_PROXY)
        .proxyAuthenticator(Authenticator.NONE)
        .authenticator(Authenticator.NONE)
        .cookieJar(CookieJar.NO_COOKIES)
        .followRedirects(false)
        .followSslRedirects(false)
        .retryOnConnectionFailure(false)
        .apply {
            if (compatibility) protocols(listOf(Protocol.HTTP_1_1))
            if (publicOnly) dns(object : Dns {
                override fun lookup(hostname: String): List<InetAddress> {
                    val addresses = Dns.SYSTEM.lookup(hostname)
                    if (addresses.isEmpty() || !addresses.all(::publicIp)) throw UnknownHostException()
                    return addresses
                }
            })
        }
        .build()

    fun publicIp(address: InetAddress): Boolean {
        if (address.isAnyLocalAddress || address.isLoopbackAddress || address.isLinkLocalAddress ||
            address.isSiteLocalAddress || address.isMulticastAddress) return false
        val b = address.address.map { it.toInt() and 255 }
        val (a, c, d) = b
        if (b.size == 4) return a != 0 && a < 224 && !(a == 100 && c in 64..127) &&
            !(a == 192 && (c == 0 && d in setOf(0, 2) || c == 88 && d == 99)) &&
            !(a == 198 && (c in 18..19 || c == 51 && d == 100)) &&
            !(a == 203 && c == 0 && d == 113)
        return b.size == 16 && a in 0x20..0x3f &&
            !(a == 0x20 && (c == 2 || c == 1 && (d < 2 || d == 0x0d && b[3] == 0xb8))) &&
            !(a == 0x3f && c == 0xff && d < 16)
    }

    fun request(args: Map<*, *>): Request {
        val raw = requireNotNull(args["url"] as? String)
        require(raw.length <= 65536 && raw.none { it <= ' ' || it == '\\' || it == '#' || it.code == 127 })
        require(!Regex("%(?:[01][0-9a-f]|7f|5c|(?![0-9a-f]{2}))", RegexOption.IGNORE_CASE).containsMatchIn(raw))
        val url = requireNotNull(raw.toHttpUrlOrNull())
        // Разбор двух библиотек должен дать один и тот же адрес назначения.
        // Особенно важно перед передачей HWID, даже для первого запроса.
        require(url.scheme == args["scheme"] && url.host == args["host"] && url.port == args["port"])
        require(url.encodedUsername.isEmpty() && url.encodedPassword.isEmpty() &&
            '@' !in raw.substringAfter("://").substringBefore('/').substringBefore('?'))
        val headers = requireNotNull(args["headers"] as? Map<*, *>)
        val builder = Request.Builder().url(url).get()
        val seen = mutableSetOf<String>()
        for ((key, value) in headers) {
            require(key is String && key.lowercase() in requestFields && value is String)
            require(seen.add(key.lowercase()) && value.all { it in ' '..'~' })
            when (key.lowercase()) {
                "if-none-match" -> require(entityTag.matches(value))
                "user-agent" -> require(value.length in 1..256)
                "accept" -> require(value == "*/*")
                else -> require(value.length in 1..64)
            }
            builder.header(key, value)
        }
        return builder.build()
    }

    // У всего сеанса один проверяемый резолвер. OkHttp может повторно
    // использовать соединение с панелью для второго формата подписки.
    fun guardDns(base: OkHttpClient, valid: () -> Boolean) = base.newBuilder()
        .dns(object : Dns {
            override fun lookup(hostname: String): List<InetAddress> {
                if (!valid()) throw IOException()
                val addresses = base.dns.lookup(hostname)
                if (!valid()) throw IOException()
                return addresses
            }
        }).build()

    fun withTimeouts(base: OkHttpClient, args: Map<*, *>, valid: () -> Boolean = { true }): OkHttpClient {
        fun millis(key: String) = requireNotNull(args[key] as? Int).also {
            require(it in 1..60_000)
        }.toLong()
        val connect = millis("connectMs")
        val receive = millis("receiveMs")
        val limit = requireNotNull(args["maxBytes"] as? Int).also { require(it in 1..MAX_BYTES) }
        return base.newBuilder()
            .connectTimeout(connect, TimeUnit.MILLISECONDS)
            .readTimeout(receive, TimeUnit.MILLISECONDS)
            .writeTimeout(receive, TimeUnit.MILLISECONDS)
            .callTimeout(connect + receive, TimeUnit.MILLISECONDS)
            .addNetworkInterceptor { chain ->
                if (!valid()) throw IOException()
                // Сетевой перехватчик видит сжатые данные. После распаковки
                // повторную проверку проводит SubscriptionExchange.read().
                val reply = chain.proceed(chain.request())
                if (reply.code != 200) reply else limitWireBody(reply, limit)
            }
            .build()
    }

    fun limitWireBody(reply: Response, limit: Int): Response {
        val body = reply.body ?: return reply
        val length = body.contentLength()
        if (length > limit) {
            reply.close()
            throw TooLarge()
        }
        val source = object : ForwardingSource(body.source()) {
            var left = limit.toLong()
            override fun read(sink: Buffer, byteCount: Long): Long {
                val n = super.read(sink, minOf(byteCount, left + 1))
                if (n > left) throw TooLarge()
                if (n > 0) left -= n
                return n
            }
        }
        return reply.newBuilder().body(source.buffer().asResponseBody(body.contentType(), length)).build()
    }

    class TooLarge : IOException()

    // Исключения OkHttp могут содержать адрес, заголовок, путь и часть
    // ответа. Через Flutter передаём только стабильное имя ошибки.
    fun failure(e: Exception): String = when (e) {
        is TooLarge -> "tooLarge"
        is UnknownHostException -> "dnsFailure"
        is SSLException -> "tlsError"
        is InterruptedIOException -> "timeout"
        is IllegalArgumentException, is UnknownServiceException -> "invalidUrl"
        else -> "noConnection"
    }
}

internal class SubscriptionExchange {
    private val cancelled = AtomicBoolean()
    @Volatile private var call: Call? = null
    private var response: Response? = null
    private var left = 0

    val finished get() = response == null
    val stopped get() = cancelled.get()

    // На основном потоке только сигнал отмены. Он прерывает и ожидание
    // заголовков, и текущее чтение ответа на рабочем потоке.
    fun cancel() {
        cancelled.set(true)
        call?.cancel()
    }

    @Synchronized
    fun start(factory: Call.Factory, args: Map<*, *>): Map<String, Any> {
        check(call == null && !stopped)
        left = requireNotNull(args["maxBytes"] as? Int)
        require(left in 1..SubscriptionHttp.MAX_BYTES)
        val active = factory.newCall(SubscriptionHttp.request(args))
        call = active
        if (stopped) active.cancel()
        val reply = active.execute()
        response = reply
        check(!stopped)
        val headers = reply.headers.toMultimap()
            .filterKeys { it.lowercase() in SubscriptionHttp.responseFields }.toMutableMap()
        if (reply.code != 200) {
            // Служебные заголовки нужны и у 404. Тело редиректа или
            // ошибки не загружаем, обработку статуса оставляем Dart.
            close()
        } else {
            val length = reply.body?.contentLength() ?: -1L
            if (length > left) throw SubscriptionHttp.TooLarge()
            if (length >= 0) headers["content-length"] = listOf(length.toString())
        }
        return mapOf("status" to reply.code, "headers" to headers)
    }

    // Один вызов со стороны Flutter — один фрагмент. Не держим всю подписку
    // в памяти Java. Для gzip здесь уже распакованные байты.
    @Synchronized
    fun read(): ByteArray? {
        check(!stopped)
        val body = checkNotNull(response).body
        val buffer = ByteArray(minOf(64 * 1024, left + 1))
        val n = body?.source()?.read(buffer) ?: -1
        check(!stopped)
        if (n < 0) {
            close()
            return null
        }
        if (n > left) throw SubscriptionHttp.TooLarge()
        left -= n
        return if (n == buffer.size) buffer else buffer.copyOf(n)
    }

    @Synchronized
    fun close() {
        val old = response
        response = null
        call = null
        runCatching { old?.close() }
    }
}
