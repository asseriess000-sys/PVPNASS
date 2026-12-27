package online.pvpnass.client

import bridge.Bridge
import bridge.SubscriptionRequest
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import okhttp3.OkHttpClient
import org.json.JSONObject
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

/** Один маршрут на весь fetch: основной ответ, повторы, редиректы и JSON.
 * Канал принадлежит FlutterEngine. Закрытие окна не затрагивает VPN. */
internal class SubscriptionChannel(messenger: BinaryMessenger, private val background: Boolean = false) {
    private val channel = MethodChannel(messenger, "pvpnass/subscription/http")
    private val workers = Executors.newFixedThreadPool(4)
    private val routes = mutableMapOf<Long, Route>()
    private val requests = mutableMapOf<Long, Exchange>()
    private var nextId = 0L
    private var detached = false

    companion object {
        private val active = ConcurrentHashMap.newKeySet<Exchange>()
        private val cancellations = ThreadPoolExecutor(2, 2, 15, TimeUnit.SECONDS,
            LinkedBlockingQueue<Runnable>()).apply { allowCoreThreadTimeOut(true) }

        // Вызывает служба под своей блокировкой. Go и закрытие HTTPS
        // вынесены на отдельный поток, чтение не блокирует отмену.
        fun sessionChanged(generation: Long) {
            RoutingTransfer.sessionChanged(generation)
            active.forEach { if (it.route.generation < generation) it.cancel() }
        }

        private fun path(origin: SubscriptionOrigin, background: Boolean): SubscriptionPath? {
            val state = VpnState.snapshot
            if (state["stopEpoch"] != VpnState.stops.current || VpnState.cleanup.failed) return null
            val route = ReleaseHttp.route(state)
            return origin.select(state["phase"], tunnel = route == InstallPolicy.Route.XRAY,
                idle = route == InstallPolicy.Route.PLATFORM && VpnState.alwaysOn != true,
                background = background, error = state["error"])
        }
    }

    private class Route(val origin: SubscriptionOrigin, private val background: Boolean, compatibility: Boolean) {
        val generation = ReleaseHttp.generation()
        val mode = path(origin, background)
        private val local = lazy {
            SubscriptionHttp.guardDns(SubscriptionHttp.client(compatibility), ::current)
        }
        private val other = lazy {
            SubscriptionHttp.guardDns(SubscriptionHttp.client(compatibility, publicOnly = true), ::current)
        }
        private val released = AtomicBoolean()

        fun current() = mode != null && !released.get() && path(origin, background) == mode &&
            generation == ReleaseHttp.generation()

        fun client(target: SubscriptionOrigin): OkHttpClient {
            check(mode != SubscriptionPath.XRAY && current())
            return if (origin == target) local.value else other.value
        }

        fun release() {
            if (released.compareAndSet(false, true)) cancellations.execute {
                for (pool in listOf(local, other)) {
                    if (pool.isInitialized()) pool.value.connectionPool.evictAll()
                }
            }
        }
    }

    private class Exchange(val route: Route) {
        private val plain = SubscriptionExchange()
        @Volatile private var tunnel: SubscriptionRequest? = null
        private val cancelled = AtomicBoolean()
        val stopped get() = cancelled.get()
        val finished get() = tunnel == null && plain.finished

        private fun valid() = !stopped && route.current()

        fun start(args: Map<*, *>): Map<String, Any> {
            check(valid())
            val target = SubscriptionOrigin.from(args)
            val request = SubscriptionHttp.request(args)
            val fields = request.headers.names().associate { it.lowercase() to request.header(it).orEmpty() }
            val mode = checkNotNull(route.mode)
            require(route.origin.permits(mode, target, args["publicFallback"] == true, fields))
            if (mode != SubscriptionPath.XRAY) {
                val client = SubscriptionHttp.withTimeouts(route.client(target), args, ::valid)
                val response = plain.start(client, args)
                require(mode.permitsResponse(response["status"] as Int))
                return response
            }
            // Пакет приложения исключён из TUN. Передаём HTTPS-запрос
            // диспетчеру активного ядра. Сокет Android здесь не создаётся.
            fun number(key: String) = requireNotNull(args[key] as? Int).toLong()
            val active = Bridge.prepareSubscription(request.url.toString(), JSONObject(fields).toString(),
                number("connectMs"), number("receiveMs"), number("maxBytes")) ?: throw RouteError()
            tunnel = active
            check(valid())
            active.start()
            val status = active.status().toInt()
            val json = JSONObject(active.headers())
            val headers = mutableMapOf<String, List<String>>()
            for (name in json.keys()) {
                val values = json.getJSONArray(name)
                headers[name] = List(values.length()) { values.getString(it) }
            }
            if (status != 200) close()
            return mapOf("status" to status, "headers" to headers)
        }

        fun read(): ByteArray? {
            check(valid())
            if (route.mode != SubscriptionPath.XRAY) return plain.read()
            val bytes = checkNotNull(tunnel).read()
            if (bytes != null && bytes.isNotEmpty()) return bytes
            close()
            return null
        }

        fun failure(e: Exception): String {
            if (e is RouteError || !route.current()) return "routeChanged"
            val request = tunnel ?: return SubscriptionHttp.failure(e)
            return when (val code = runCatching { request.failure() }.getOrNull()) {
                "tooLarge", "timeout", "tlsError" -> code
                else -> "noConnection"
            }
        }

        fun cancel() {
            if (cancelled.compareAndSet(false, true)) cancellations.execute {
                plain.cancel()
                close()
            }
        }

        fun close() {
            val request = tunnel
            tunnel = null
            runCatching { request?.cancel() }
            plain.close()
        }
    }

    private class RouteError : Exception()

    init { channel.setMethodCallHandler(::handle) }

    private fun handle(method: MethodCall, result: MethodChannel.Result) {
        val args = method.arguments as? Map<*, *> ?: return result.error("invalidUrl", null, null)
        val routeId = (args["route"] as? Number)?.toLong()
        when (method.method) {
            "acquire" -> {
                val source = runCatching { SubscriptionOrigin.from(args) }.getOrNull()
                    ?: return result.error("invalidUrl", null, null)
                val route = Route(source, background, args["compatibility"] == true)
                val mode = route.mode
                if (mode == null || !route.current()) return result.error("routeChanged", null, null)
                val id = ++nextId
                routes[id] = route
                return result.success(mapOf("id" to id, "path" to mode.name.lowercase()))
            }
            "finishRoute" -> {
                val route = routes.remove(routeId) ?: return result.success(false)
                val current = route.current()
                requests.filterValues { it.route === route }.forEach { (id, exchange) ->
                    requests.remove(id)
                    active.remove(exchange)
                    exchange.cancel()
                }
                route.release()
                return result.success(current)
            }
            // Все соединения операции освобождает finishRoute.
            "close" -> return result.success(null)
        }
        val id = (args["id"] as? Number)?.toLong() ?: return result.error("invalidUrl", null, null)
        val opening = method.method == "get"
        val request = when (method.method) {
            "cancel" -> {
                requests.remove(id)?.let { active.remove(it); it.cancel() }
                return result.success(null)
            }
            "get" -> {
                val route = routes[routeId] ?: return result.error("routeChanged", null, null)
                if (id in requests) return result.error("cancelled", null, null)
                if (!route.current()) return result.error("routeChanged", null, null)
                Exchange(route).also { requests[id] = it; active.add(it) }
            }
            "read" -> requests[id] ?: return result.error("cancelled", null, null)
            else -> return result.notImplemented()
        }
        workers.execute {
            var failure: String? = null
            val value = try {
                if (opening) request.start(args) else request.read()
            } catch (e: Exception) {
                failure = request.failure(e)
                request.close()
                null
            }
            val finished = request.finished
            VpnState.main.post {
                if (detached) return@post
                if (finished || request.stopped || !request.route.current()) {
                    if (requests[id] === request) requests.remove(id)
                    active.remove(request)
                    if (!finished) request.cancel()
                }
                when {
                    !request.route.current() -> result.error("routeChanged", null, null)
                    request.stopped -> result.error("cancelled", null, null)
                    failure != null -> result.error(failure, null, null)
                    else -> result.success(value)
                }
            }
        }
    }

    fun detach() {
        detached = true
        channel.setMethodCallHandler(null)
        requests.values.forEach { active.remove(it); it.cancel() }
        requests.clear()
        routes.values.forEach { it.release() }
        routes.clear()
        workers.shutdown()
    }
}
