package online.pvpnass.client

import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import okhttp3.OkHttpClient
import java.util.concurrent.Executors

/** Канал принадлежит FlutterEngine. Закрытие окна не затрагивает VPN. */
internal class SubscriptionChannel(messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "pvpnass/subscription/http")
    // Одна операция обновления может запросить ссылки, затем JSON.
    // Другие подписки и повторное обновление получают отдельный пул.
    private val sessions = mutableMapOf<Long, Lazy<OkHttpClient>>()
    private val workers = Executors.newFixedThreadPool(4)
    private val requests = mutableMapOf<Long, SubscriptionExchange>()
    private var detached = false

    init { channel.setMethodCallHandler(::handle) }

    private fun handle(method: MethodCall, result: MethodChannel.Result) {
        val args = method.arguments as? Map<*, *> ?: return result.error("invalidUrl", null, null)
        val session = (args["session"] as? Number)?.toLong()
        if (method.method == "close") {
            sessions.remove(session)?.let(::release)
            return result.success(null)
        }
        val id = (args["id"] as? Number)?.toLong() ?: return result.error("invalidUrl", null, null)
        val opening = method.method == "get"
        val client = if (opening) {
            if (session == null) return result.error("invalidUrl", null, null)
            sessions.getOrPut(session) { lazy { SubscriptionHttp.client() } }
        } else null
        val request = when (method.method) {
            "cancel" -> {
                requests.remove(id)?.let(::cancel)
                return result.success(null)
            }
            "get" -> {
                if (id in requests) return result.error("cancelled", null, null)
                SubscriptionExchange().also { requests[id] = it }
            }
            "read" -> requests[id] ?: return result.error("cancelled", null, null)
            else -> return result.notImplemented()
        }
        workers.execute {
            var failure: String? = null
            val value = try {
                if (client != null) request.start(SubscriptionHttp.withTimeouts(client.value, args), args)
                else request.read()
            } catch (e: Exception) {
                failure = SubscriptionHttp.failure(e)
                request.close()
                null
            }
            val finished = request.finished
            VpnState.main.post {
                if (detached) return@post
                if (request.stopped) {
                    result.error("cancelled", null, null)
                    return@post
                }
                if (finished && requests[id] === request) requests.remove(id)
                if (failure == null) result.success(value)
                else result.error(failure, null, null)
            }
        }
    }

    private fun cancel(request: SubscriptionExchange) {
        request.cancel()
        workers.execute { request.close() }
    }

    private fun release(client: Lazy<OkHttpClient>) {
        workers.execute { if (client.isInitialized()) client.value.connectionPool.evictAll() }
    }

    fun detach() {
        detached = true
        channel.setMethodCallHandler(null)
        requests.values.forEach(::cancel)
        requests.clear()
        sessions.values.forEach(::release)
        sessions.clear()
        workers.shutdown()
    }
}
