package online.pvpnass.client

import android.os.SystemClock
import bridge.Bridge
import bridge.UpdateRequest
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.nio.ByteBuffer
import java.util.concurrent.ArrayBlockingQueue
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference

/**
 * Отправитель по https://docs.incy.cc/tv-relay/. Открытие расходует одну
 * попытку кода. Ссылка появляется только после отдельного согласия в UI.
 * Адрес, метод и заголовки запроса задаёт мост. Пути мимо Xray здесь нет.
 */
internal class TelevisionChannel(messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "pvpnass/tv")
    @Volatile private var visible = false
    // Храним только случайные идентификаторы окна с результатами. Старое
    // нажатие или задержавшийся cancel не затрагивают новое подтверждение.
    private val retired = linkedMapOf<String, String>()

    companion object {
        // Один разовый перенос на процесс, даже при двух окнах приложения.
        @Volatile private var active: Attempt? = null
        private val worker = ThreadPoolExecutor(1, 1, 15, TimeUnit.SECONDS,
            ArrayBlockingQueue<Runnable>(1)).apply { allowCoreThreadTimeOut(true) }
        private val cancels = Executors.newSingleThreadExecutor()

        // Вызывается службой под блокировкой. Никаких обращений к Go здесь.
        fun sessionChanged(generation: Long) {
            val item = active ?: return
            if (item.permit.route.generation < generation) {
                VpnState.main.post { item.finish("changed") }
            }
        }

        private fun read(request: UpdateRequest): String {
            val bytes = ByteArray(TelevisionPolicy.maxParameters + 1)
            var used = 0
            while (used < bytes.size) {
                val data = request.read((bytes.size - used).toLong())
                if (data == null || data.isEmpty()) break
                check(data.size <= bytes.size - used)
                data.copyInto(bytes, used)
                used += data.size
            }
            check(used < bytes.size)
            return Charsets.UTF_8.newDecoder().decode(ByteBuffer.wrap(bytes, 0, used)).toString()
        }
    }

    init { channel.setMethodCallHandler(::handle) }

    fun onVisible(value: Boolean) {
        visible = value
        if (!value) own()?.finish("cancelled")
    }

    fun detach() {
        onVisible(false)
        channel.setMethodCallHandler(null)
        retired.clear()
    }

    private fun own() = active?.takeIf { it.owner === this }

    private fun route(): TelevisionRoute? {
        if (!visible) return null
        val generation = ReleaseHttp.generation()
        val state = VpnState.snapshot
        val permitted = ReleaseHttp.route(state) == InstallPolicy.Route.XRAY
        return TelevisionPolicy.route(state, VpnState.stops.current, generation,
            permitted && generation == ReleaseHttp.generation())
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        val args = call.arguments as? Map<*, *> ?: return result.success("invalid")
        val id = args["id"] as? String ?: return result.success("invalid")
        if (!TelevisionPolicy.id(id)) return result.success("invalid")
        val item = own()?.takeIf { it.id == id }
        when (call.method) {
            "cancel" -> {
                if (args.size != 1) return result.success("invalid")
                item?.finish("cancelled")
                result.success("cancelled")
            }
            "open" -> {
                val code = args["code"] as? String ?: return result.success("invalid")
                if (args.size != 2 || !TelevisionPolicy.code(code)) return result.success("invalid")
                retired[id]?.let { return result.success(it) }
                if (active != null) return result.success(if (item == null) "limited" else "used")
                val route = route() ?: return result.success("changed")
                val permit = TelevisionPermit(route, SystemClock.elapsedRealtime())
                val next = Attempt(id, code, permit)
                active = next
                VpnState.main.postDelayed(next.expire, TelevisionPolicy.lifetime)
                next.start(result, null)
            }
            "send" -> {
                if (item == null) return result.success(retired[id] ?: "expired")
                val link = args["link"] as? String ?: return result.success("invalid")
                if (args.size != 2 || !TelevisionPolicy.link(link, SubscriptionHttp::publicIp)) {
                    return result.success("invalid")
                }
                val state = route()
                val now = SystemClock.elapsedRealtime()
                item.permit.problem(now, state)?.let {
                    item.finish(it)
                    return result.success(it)
                }
                if (!item.permit.claim(now, state)) return result.success("used")
                item.start(result, link)
            }
            else -> result.success("invalid")
        }
    }

    private inner class Attempt(val id: String, val code: String, val permit: TelevisionPermit) {
        val owner get() = this@TelevisionChannel
        private var parameters: String? = null
        private var pending: MethodChannel.Result? = null
        private val current = AtomicReference<UpdateRequest?>()
        val expire = Runnable { finish("expired") }
        private val timeout = Runnable { finish("failed") }

        fun start(result: MethodChannel.Result, link: String?) {
            pending = result
            val data = parameters
            parameters = null
            VpnState.main.postDelayed(timeout, TelevisionPolicy.timeout)
            try {
                worker.execute { exchange(link, data) }
            } catch (_: RejectedExecutionException) {
                finish("limited")
            }
        }

        private fun valid() = permit.problem(SystemClock.elapsedRealtime(), route()) == null

        private fun exchange(link: String?, data: String?) {
            val post = link != null
            var answer = "failed"
            var received: String? = null
            var reply = false
            try {
                check(valid())
                val body = if (link == null) "" else Bridge.sealTelevision(code, checkNotNull(data), link)
                if (post && (body.isNullOrEmpty() || body.length > TelevisionPolicy.maxSealed ||
                        body.toByteArray().size > TelevisionPolicy.maxSealed)) {
                    answer = "invalid"
                    return
                }
                check(valid())
                val request = checkNotNull(Bridge.prepareTelevision(code, body))
                current.set(request)
                if (post) check(permit.dispatch(SystemClock.elapsedRealtime(), route()))
                else check(valid())
                request.start()
                val status = request.status().toInt()
                if (!post && status == 200) {
                    val text = read(request)
                    if (Bridge.validTelevision(code, text)) {
                        received = text
                        answer = "ready"
                    } else answer = "invalid"
                } else {
                    val destroyed = status == 429 && runCatching {
                        JSONObject(read(request)).optString("error") == "too_many_attempts"
                    }.getOrDefault(false)
                    answer = TelevisionPolicy.status(status, post, destroyed)
                    reply = true
                }
            } catch (_: Exception) {
                // Не передаём ОС, Flutter или журналу сообщение с кодом,
                // адресом подписки или фрагментом ответа.
            } catch (_: LinkageError) {
                // При несовместимом мосте других транспортов нет.
            } finally {
                current.getAndSet(null)?.let { runCatching { it.cancel() } }
                VpnState.main.post { complete(answer, received, reply) }
            }
        }

        private fun complete(answer: String, data: String?, reply: Boolean) {
            if (active !== this) return
            val state = route()
            val now = SystemClock.elapsedRealtime()
            permit.problem(now, state)?.let { return finish(it) }
            if (data == null || !permit.ready(now, state)) return finish(answer, reply)
            VpnState.main.removeCallbacks(timeout)
            parameters = data
            val result = pending
            pending = null
            result?.success("ready")
        }

        fun finish(reason: String, reply: Boolean = false) {
            if (active !== this) return
            val outcome = permit.close(reason, reply)
            active = null
            parameters = null
            VpnState.main.removeCallbacks(expire)
            VpnState.main.removeCallbacks(timeout)
            current.getAndSet(null)?.let { current ->
                cancels.execute { runCatching { current.cancel() } }
            }
            retired[id] = when (outcome) {
                "changed", "cancelled", "expired", "unknown" -> outcome
                else -> "used"
            }
            if (retired.size > 64) retired.remove(retired.keys.first())
            val result = pending
            pending = null
            result?.success(outcome)
        }
    }
}
