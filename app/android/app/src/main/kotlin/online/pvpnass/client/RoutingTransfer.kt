package online.pvpnass.client

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.UserManager
import io.flutter.plugin.common.MethodChannel
import okhttp3.Call
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

/** Короткая загрузка правил. Прямой выход возможен только при полном
 * простое служб. В активном VPN пакет приложения исключён из TUN. */
internal class RoutingTransfer private constructor(
    private val context: Context,
    private val key: Key,
    private val background: Boolean,
    private val permit: () -> Boolean,
) {
    private class Key(val owner: MethodChannel, val id: Long) {
        override fun equals(other: Any?) = other is Key && other.owner === owner && other.id == id
        override fun hashCode() = 31 * System.identityHashCode(owner) + id.hashCode()
    }

    private val generation = ReleaseHttp.generation()
    private val stopped = AtomicBoolean()
    private val detached = AtomicBoolean()
    @Volatile private var call: Call? = null

    companion object {
        private fun pool() = ThreadPoolExecutor(1, 1, 15, TimeUnit.SECONDS,
            LinkedBlockingQueue<Runnable>()).apply { allowCoreThreadTimeOut(true) }
        private val worker = pool()
        private val cancel = pool()
        private val active = ConcurrentHashMap<Key, RoutingTransfer>()

        fun ready(context: Context, background: Boolean): Network? = runCatching {
            val state = VpnState.snapshot
            if (!RoutingHttp.permits(state, VpnState.stops.current, VpnState.alwaysOn,
                    ReleaseHttp.route(state) == InstallPolicy.Route.PLATFORM,
                    VpnState.visible, background) ||
                !context.getSystemService(UserManager::class.java).isUserUnlocked) return null
            val manager = context.getSystemService(ConnectivityManager::class.java)
            val network = manager.activeNetwork ?: return null
            val caps = manager.getNetworkCapabilities(network) ?: return null
            if (!caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) ||
                !caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) ||
                !caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN) ||
                caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN) ||
                background && (manager.isActiveNetworkMetered ||
                    !caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)) ||
                !VpnAdmission.canStart(context) || network != manager.activeNetwork) return null
            network
        }.getOrNull()

        fun start(
            app: Context, channel: MethodChannel, args: Any?, result: MethodChannel.Result,
            background: Boolean, permit: () -> Boolean,
        ) {
            val map = args as? Map<*, *> ?: return result.error("invalid", null, null)
            val id = (map["id"] as? Number)?.toLong()
            val url = map["url"] as? String
            val host = map["host"] as? String
            val packages = map["packages"] as? Boolean
            if (map["background"] != background || map.size != 5 || id == null || id < 1 ||
                url == null || host == null || packages == null || background && packages) {
                return result.error("invalid", null, null)
            }
            val key = Key(channel, id)
            val transfer = RoutingTransfer(app, key, background, permit)
            if (active.size >= 4 || active.putIfAbsent(key, transfer) != null) {
                return result.error("unavailable", null, null)
            }
            worker.execute { transfer.run(url, host, packages, result) }
        }

        fun cancel(channel: MethodChannel, id: Any?) {
            val number = (id as? Number)?.toLong() ?: return
            active[Key(channel, number)]?.stop()
        }

        fun stop(channel: MethodChannel, detach: Boolean) {
            active.values.forEach {
                if (it.key.owner === channel && (detach || it.background)) {
                    if (detach) it.detached.set(true)
                    it.stop()
                }
            }
        }

        // Вызывается службой под блокировкой. Синхронно отзываем разрешение,
        // сам сокет закрывается отдельно от VPN и очереди загрузок.
        fun sessionChanged(generation: Long) {
            active.values.forEach { if (it.generation < generation) it.stop() }
        }
    }

    private fun stop() {
        if (stopped.compareAndSet(false, true)) cancel.execute { runCatching { call?.cancel() } }
    }

    private fun current() = !stopped.get() && generation == ReleaseHttp.generation() && permit()

    private fun run(raw: String, host: String, packages: Boolean, result: MethodChannel.Result) {
        val network = ready(context, background)
        fun valid() = network != null && current() && ready(context, background) == network && current()
        val bytes = runCatching {
            check(valid())
            val request = RoutingHttp.request(raw, host, packages)
            val client = RoutingHttp.client(::valid)
            val running = client.newCall(request)
            call = running
            check(valid())
            RoutingHttp.body(running.execute(), packages, ::valid)
        }.getOrNull()
        call = null
        val allowed = valid()
        VpnState.main.post {
            active.remove(key, this)
            if (detached.get()) return@post
            when {
                !allowed || !current() -> result.error("routeChanged", null, null)
                bytes == null -> result.error("unavailable", null, null)
                else -> result.success(bytes)
            }
        }
    }
}
