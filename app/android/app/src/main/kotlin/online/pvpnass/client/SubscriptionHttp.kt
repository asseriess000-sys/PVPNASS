package online.pvpnass.client

import okhttp3.Authenticator
import okhttp3.Call
import okhttp3.CookieJar
import okhttp3.HttpUrl.Companion.toHttpUrlOrNull
import okhttp3.OkHttpClient
import okhttp3.Protocol
import okhttp3.Request
import okhttp3.Response
import java.io.IOException
import java.io.InterruptedIOException
import java.net.Proxy
import java.net.UnknownHostException
import java.net.UnknownServiceException
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import javax.net.ssl.SSLException

/** У этого клиента нет собственного списка сертификатов или хранилища
 * cookies. За повторы, переходы и отправку HWID отвечает SubscriptionClient. */
internal object SubscriptionHttp {
    const val MAX_BYTES = 10 * 1024 * 1024
    private val requestFields = setOf("accept", "user-agent", "x-hwid", "x-device-os",
        "x-ver-os", "x-device-model")

    fun client() = OkHttpClient.Builder()
        .proxy(Proxy.NO_PROXY)
        .proxyAuthenticator(Authenticator.NONE)
        .authenticator(Authenticator.NONE)
        .cookieJar(CookieJar.NO_COOKIES)
        .followRedirects(false)
        .followSslRedirects(false)
        .retryOnConnectionFailure(false)
        .protocols(listOf(Protocol.HTTP_1_1))
        .build()

    fun request(args: Map<*, *>): Request {
        val raw = requireNotNull(args["url"] as? String)
        require(raw.none { it <= ' ' || it == '\\' || it == '#' })
        val url = requireNotNull(raw.toHttpUrlOrNull())
        // Разбор двух библиотек должен дать один и тот же адрес назначения.
        // Особенно важно перед передачей HWID, даже для первого запроса.
        require(url.scheme == args["scheme"] && url.host == args["host"] && url.port == args["port"])
        require(url.encodedUsername.isEmpty() && url.encodedPassword.isEmpty() &&
            '@' !in raw.substringAfter("://").substringBefore('/').substringBefore('?'))
        val headers = requireNotNull(args["headers"] as? Map<*, *>)
        val builder = Request.Builder().url(url).get()
        for ((key, value) in headers) {
            require(key is String && key.lowercase() in requestFields && value is String)
            require(value.all { it in ' '..'~' })
            builder.header(key, value)
        }
        return builder.build()
    }

    fun withTimeouts(base: OkHttpClient, args: Map<*, *>): OkHttpClient {
        fun millis(key: String) = requireNotNull(args[key] as? Int).also {
            require(it in 1..60_000)
        }.toLong()
        return base.newBuilder()
            .connectTimeout(millis("connectMs"), TimeUnit.MILLISECONDS)
            .readTimeout(millis("receiveMs"), TimeUnit.MILLISECONDS)
            .writeTimeout(millis("receiveMs"), TimeUnit.MILLISECONDS)
            .build()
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
        val headers = reply.headers.toMultimap().filterKeys {
            !it.equals("set-cookie", true) && !it.equals("set-cookie2", true) &&
                !it.equals("content-length", true)
        }.toMutableMap()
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
