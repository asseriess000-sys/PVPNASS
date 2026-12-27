package online.pvpnass.client

import bridge.Bridge
import bridge.UpdateRequest
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import okhttp3.Call
import okhttp3.CookieJar
import okhttp3.HttpUrl.Companion.toHttpUrlOrNull
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.Response
import java.io.Closeable
import java.io.InputStream
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong

/**
 * Пакет приложения исключён из TUN. Для действующего сеанса используем
 * диспетчер самого Xray с исходными правилами и DNS. Сбой, смена сервера или
 * сети завершают загрузку. Никакого повторного запроса в обход этих правил.
 */
internal object ReleaseHttp {
    private val fields = listOf("content-length", "content-type", "etag", "link", "location",
        "retry-after", "x-ratelimit-remaining", "x-ratelimit-reset")
    private val epoch = AtomicLong()
    private val transfers = ConcurrentHashMap.newKeySet<Transfer>()
    val transferring get() = transfers.isNotEmpty()
    private data class Key(val owner: MainActivity, val id: Int)
    private val streams = ConcurrentHashMap<Key, Transfer>()
    private fun pool(size: Int) = ThreadPoolExecutor(size, size, 15, TimeUnit.SECONDS,
        LinkedBlockingQueue<Runnable>()).apply { allowCoreThreadTimeOut(true) }
    private val worker = pool(3)
    private val cancel = pool(1)
    private val platform by lazy {
        OkHttpClient.Builder()
            .cookieJar(CookieJar.NO_COOKIES)
            .followRedirects(false)
            .followSslRedirects(false)
            .retryOnConnectionFailure(false)
            .connectTimeout(12, TimeUnit.SECONDS)
            .readTimeout(25, TimeUnit.SECONDS)
            .callTimeout(5, TimeUnit.MINUTES)
            .build()
    }

    // Вызывается службой под собственной блокировкой. Здесь нет ожидания,
    // открытия сокетов и вызовов Go. Новый запрос получает новое поколение.
    fun sessionChanged() {
        val generation = epoch.incrementAndGet()
        ReserveHealth.sessionChanged()
        SubscriptionChannel.sessionChanged(generation)
        TelevisionChannel.sessionChanged(generation)
        if (transfers.isNotEmpty()) cancel.execute {
            transfers.filter { it.generation < generation }.forEach { it.close() }
        }
    }

    fun generation(): Long = epoch.get()

    fun cancelAsync(transfer: Transfer) = cancel.execute { transfer.close() }

    fun route(state: Map<String, Any?> = VpnState.snapshot) =
        if (VpnState.cleanup.failed || VpnState.pending != null) InstallPolicy.Route.BLOCKED
        else InstallPolicy.route(state["phase"], state["error"],
            idle = VpnState.background == null &&
                VpnState.switchVpn == null && VpnState.protectionStatus == null &&
                VpnState.proxyAccess == null && VpnState.refreshStats == null)

    // Режим баз выбирает только служба Android. Канал Flutter создаёт
    // обычный Transfer и не принимает от клиента такой параметр.
    class Transfer(private val geo: Boolean = false) : Closeable {
        val generation = epoch.get()
        private val route = ReleaseHttp.route()
        private val closed = AtomicBoolean()
        private val busy = AtomicBoolean()
        @Volatile private var tunnel: UpdateRequest? = null
        @Volatile private var plain: Call? = null
        @Volatile private var response: Response? = null
        private var input: InputStream? = null
        private var page = 0
        private var redirect: String? = null

        init {
            transfers.add(this)
            ReserveHealth.interrupt()
        }

        private fun valid() {
            check(!closed.get() && generation == epoch.get() &&
                route != InstallPolicy.Route.BLOCKED &&
                route == ReleaseHttp.route())
        }

        private fun reset() {
            val current = tunnel
            val call = plain
            val opened = response
            tunnel = null
            plain = null
            response = null
            input = null
            runCatching { current?.cancel() }
            runCatching { call?.cancel() }
            runCatching { opened?.close() }
        }

        override fun close() {
            if (closed.compareAndSet(false, true)) {
                transfers.remove(this)
                reset()
            }
        }

        fun open(step: Int, address: String, agent: String, etag: String = ""): Map<String, Any> {
            check(busy.compareAndSet(false, true))
            try {
                valid()
                require(step == page + 1 && step in 1..8 &&
                    InstallPolicy.permits(address, geo, redirect == address))
                redirect = null
                require(agent.length in 1..256 && agent.startsWith("PVPNASS/") && etag.length <= 2048 &&
                    (agent + etag).all { it in ' '..'~' })
                val url = requireNotNull(address.toHttpUrlOrNull())
                require(url.toString() == address &&
                    (etag.isEmpty() || url.host == "api.github.com"))
                reset()
                page = step
                val headers = mutableMapOf<String, String>()
                val status: Int
                if (route == InstallPolicy.Route.XRAY) {
                    val request = checkNotNull(if (geo) Bridge.prepareGeo(address, agent, etag)
                        else Bridge.prepareUpdate(address, agent, etag))
                    tunnel = request
                    valid()
                    request.start()
                    status = request.status().toInt()
                    for (field in fields) {
                        val value = request.header(field)
                        if (!value.isNullOrEmpty()) headers[field] = value
                    }
                } else {
                    val builder = Request.Builder().url(url)
                        .header("User-Agent", agent)
                        .header("Accept-Encoding", "identity")
                    if (url.host == "api.github.com") {
                        builder.header("Accept", "application/vnd.github+json")
                        if (etag.isNotEmpty()) builder.header("If-None-Match", etag)
                    }
                    val call = platform.newCall(builder.build())
                    plain = call
                    valid()
                    val opened = call.execute()
                    response = opened
                    require(opened.header("Content-Encoding").let {
                        it == null || it.equals("identity", true)
                    })
                    status = opened.code
                    for (field in fields) opened.header(field)?.let { headers[field] = it }
                    input = opened.body?.byteStream()
                }
                valid()
                if (url.host != "api.github.com" && status in listOf(301, 302, 303, 307, 308)) {
                    redirect = headers["location"]?.let { url.resolve(it)?.toString() }
                }
                return mapOf("status" to status, "headers" to headers)
            } catch (e: Exception) {
                // cancel() мог совпасть с публикацией нового ресурса.
                reset()
                throw e
            } finally { busy.set(false) }
        }

        fun read(step: Int): ByteArray {
            check(busy.compareAndSet(false, true))
            try {
                valid()
                check(page == step && step > 0)
                val request = tunnel
                val chunk = if (request != null) {
                    // Один TLS-фрагмент обычно меньше 16 КиБ. Объединяем
                    // несколько фрагментов до перехода из Kotlin во Flutter.
                    val data = ByteArray(128 * 1024)
                    var offset = 0
                    while (offset < data.size) {
                        val part = request.read((data.size - offset).toLong())
                        if (part == null || part.isEmpty()) break
                        part.copyInto(data, offset)
                        offset += part.size
                    }
                    if (offset == data.size) data else data.copyOf(offset)
                } else {
                    val data = ByteArray(128 * 1024)
                    val length = checkNotNull(input).read(data)
                    if (length == data.size) data else data.copyOf(maxOf(0, length))
                }
                valid()
                return chunk
            } finally { busy.set(false) }
        }
    }

    fun handle(owner: MainActivity, call: MethodCall, result: MethodChannel.Result) {
        val id = call.argument<Int>("id") ?: 0
        val step = call.argument<Int>("step") ?: 0
        val key = Key(owner, id)
        if (call.method == "releaseClose") {
            streams.remove(key)?.let { cancel.execute { it.close() } }
            result.success(null)
            return
        }
        if (call.method == "releaseOpen" && step == 1 && id > 0 &&
            streams.size < 4 && !streams.containsKey(key)) streams[key] = Transfer()
        val transfer = streams[key]
        if (transfer == null) {
            result.error("release_busy", null, null)
            return
        }
        worker.execute {
            try {
                val value: Any = if (call.method == "releaseOpen")
                    transfer.open(step, call.argument<String>("url").orEmpty(),
                        call.argument<String>("agent").orEmpty(), call.argument<String>("etag").orEmpty())
                else transfer.read(step)
                VpnState.main.post {
                    if (streams[key] === transfer) result.success(value)
                    else result.error("release_closed", null, null)
                }
            } catch (_: Exception) {
                streams.remove(key, transfer)
                transfer.close()
                VpnState.main.post { result.error("release_network", null, null) }
            }
        }
    }

    fun detach(owner: MainActivity) {
        for (key in streams.keys) {
            if (key.owner === owner) streams.remove(key)?.let { cancel.execute { it.close() } }
        }
    }
}
