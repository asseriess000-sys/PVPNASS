package online.pvpnass.client

import android.app.Activity
import android.app.Application
import android.content.Context
import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.net.Inet4Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import java.util.concurrent.Semaphore
import java.util.concurrent.atomic.AtomicBoolean

// Внешние входы живут только в рамках текущего запуска. Конфиг Xray слушает
// исключительно loopback и сам проверяет случайный пароль для обоих протоколов.
internal object ProxyShare {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    @Volatile private var current: Session? = null

    @Synchronized fun stop() {
        val old = current
        current = null
        old?.close()
    }

    @Synchronized private fun expire(session: Session) {
        if (current === session) stop()
    }

    fun handle(context: Context, call: MethodCall, result: MethodChannel.Result) {
        val app = context.applicationContext as Application
        val access = VpnState.proxyAccess
        val peer = call.argument<String>("peer")
        val enabled = call.argument<Boolean>("enabled") == true
        worker.execute {
            try {
                if (call.method == "proxyShare") {
                    if (!enabled) stop()
                    else if (access != null && peer != null) start(app, access, peer)
                    else throw IllegalStateException()
                }
                val session = current
                if (session != null && !session.valid()) expire(session)
                val response = current?.info() ?: emptyMap<String, Any>()
                main.post { result.success(response) }
            } catch (_: IllegalArgumentException) {
                main.post { result.error("peer", null, null) }
            } catch (_: Exception) {
                main.post { result.error("unavailable", null, null) }
            }
        }
    }

    private fun wifi(cm: ConnectivityManager, network: Network): Boolean {
        val c = cm.getNetworkCapabilities(network) ?: return false
        return c.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) &&
            c.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN) &&
            cm.activeNetwork == network
    }

    @Synchronized private fun start(app: Application, access: Map<String, Any>, peer: String) {
        check(VpnState.proxyAccess === access && VpnState.snapshot["phase"] == "connected")
        val cm = app.getSystemService(ConnectivityManager::class.java)
        val network = checkNotNull(cm.activeNetwork)
        check(wifi(cm, network))
        val addresses = checkNotNull(cm.getLinkProperties(network)).linkAddresses
            .filter { it.address is Inet4Address && it.address.isSiteLocalAddress }
        check(addresses.isNotEmpty())
        val address = addresses.singleOrNull {
            SharePolicy.allowed(it.address.hostAddress ?: "", it.prefixLength, peer)
        } ?: throw IllegalArgumentException()
        stop()
        val share = Session(app, cm, network, access, address.address, address.prefixLength, peer)
        try {
            current = share
            share.open()
        } catch (e: Exception) {
            stop()
            throw e
        }
    }

    private class Session(
        val app: Application, val cm: ConnectivityManager, val network: Network, val access: Map<String, Any>,
        val host: InetAddress, val prefix: Int, val peer: String
    ) : ConnectivityManager.NetworkCallback(), Application.ActivityLifecycleCallbacks {
        private val sockets = ConcurrentHashMap.newKeySet<Socket>()
        private val listeners = mutableMapOf<String, ServerSocket>()
        private val limit = Semaphore(16)
        private val threads = Executors.newCachedThreadPool()
        private val closed = AtomicBoolean()
        private val deadline = SystemClock.elapsedRealtime() + SharePolicy.durationMs
        private val timeout = Runnable { expire(this) }

        // Сверяем срок на каждом блоке в обе стороны без запросов к Android
        // о сети. Системные запросы остаются на границах соединения.
        private fun live(): Boolean = !closed.get() && VpnState.proxyAccess === access &&
            VpnState.snapshot["phase"] == "connected" && SystemClock.elapsedRealtime() < deadline

        fun valid(): Boolean = live() &&
            wifi(cm, network) && cm.getLinkProperties(network)?.let(::unchanged) == true

        override fun onActivityResumed(activity: Activity) {
            // Handler.postDelayed не учитывает глубокий сон. При возврате
            // на любой экран закроем и просроченные простаивающие сокеты.
            worker.execute { if (!runCatching { valid() }.getOrDefault(false)) expire(this) }
        }
        override fun onActivityCreated(activity: Activity, state: Bundle?) {}
        override fun onActivityStarted(activity: Activity) {}
        override fun onActivityPaused(activity: Activity) {}
        override fun onActivityStopped(activity: Activity) {}
        override fun onActivitySaveInstanceState(activity: Activity, state: Bundle) {}
        override fun onActivityDestroyed(activity: Activity) {}

        private fun unchanged(links: LinkProperties) = links.linkAddresses.any {
            it.address == host && it.prefixLength == prefix
        }

        override fun onLost(network: Network) {
            if (network == this.network) expire(this)
        }
        override fun onAvailable(network: Network) {
            if (network != this.network) expire(this)
        }
        override fun onLinkPropertiesChanged(network: Network, links: LinkProperties) {
            if (network == this.network && !unchanged(links)) expire(this)
        }

        fun open() {
            app.registerActivityLifecycleCallbacks(this)
            cm.registerDefaultNetworkCallback(this)
            for (key in listOf("socksPort", "httpPort")) {
                val server = ServerSocket()
                listeners[key] = server
                server.bind(InetSocketAddress(host, 0), 8)
            }
            check(valid())
            main.postDelayed(timeout, SharePolicy.durationMs)
            for ((key, server) in listeners) {
                val port = access[key] as Int
                threads.execute {
                    try {
                        while (!closed.get()) accept(server.accept(), port)
                    } catch (_: Exception) {
                        expire(this)
                    }
                }
            }
        }

        fun info(): Map<String, Any> = mapOf(
            "host" to checkNotNull(host.hostAddress), "peer" to peer,
            "socksPort" to listeners.getValue("socksPort").localPort,
            "httpPort" to listeners.getValue("httpPort").localPort
        )

        private fun accept(remote: Socket, port: Int) {
            if (!live()) {
                remote.close()
                expire(this)
                return
            }
            if (remote.inetAddress.hostAddress != peer || !limit.tryAcquire()) {
                remote.close()
                return
            }
            val local = Socket()
            sockets.add(remote)
            sockets.add(local)
            if (closed.get()) {
                drop(remote, local)
                return
            }
            threads.execute {
                try {
                    if (!valid()) return@execute
                    remote.soTimeout = 120_000
                    local.soTimeout = 120_000
                    local.connect(InetSocketAddress("127.0.0.1", port), 3000)
                    if (!valid()) return@execute
                    val response = threads.submit { copy(local, remote) }
                    copy(remote, local)
                    response.get()
                } catch (_: Exception) {
                    // Закрытие одной пары не останавливает остальные.
                } finally {
                    drop(remote, local)
                }
            }
        }

        private fun copy(input: Socket, output: Socket) {
            try {
                if (!SharePolicy.forward(input.getInputStream(), output.getOutputStream(), ::live)) {
                    expire(this)
                    return
                }
                output.shutdownOutput()
            } catch (_: Exception) {
                runCatching { input.close() }
                runCatching { output.close() }
            }
        }

        private fun drop(a: Socket, b: Socket) {
            for (s in listOf(a, b)) {
                sockets.remove(s)
                runCatching { s.close() }
            }
            limit.release()
        }

        fun close() {
            if (!closed.compareAndSet(false, true)) return
            main.removeCallbacks(timeout)
            app.unregisterActivityLifecycleCallbacks(this)
            runCatching { cm.unregisterNetworkCallback(this) }
            for (s in listeners.values) runCatching { s.close() }
            for (s in sockets) runCatching { s.close() }
            threads.shutdownNow()
        }
    }
}
