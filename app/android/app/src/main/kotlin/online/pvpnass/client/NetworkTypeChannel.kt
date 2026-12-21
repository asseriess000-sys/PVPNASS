package online.pvpnass.client

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel

/** Пассивный наблюдатель для фильтра списка. Не запрашивает сеть, не хранит
 * идентификаторы Wi-Fi и не участвует в управлении службой или замерами. */
internal class NetworkTypeChannel(context: Context, messenger: BinaryMessenger) : EventChannel.StreamHandler {
    private val channel = EventChannel(messenger, "pvpnass/network")
    private val cm = context.applicationContext.getSystemService(ConnectivityManager::class.java)
    private var events: EventChannel.EventSink? = null
    private var active: Watch? = null
    private var visible = false

    init { channel.setStreamHandler(this) }

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
        stop()
        events = sink
        if (visible) start()
    }

    override fun onCancel(arguments: Any?) {
        events = null
        stop()
    }

    fun onVisible(value: Boolean) {
        visible = value
        if (value) start() else stop()
    }

    fun detach() {
        channel.setStreamHandler(null)
        onCancel(null)
    }

    private fun start() {
        if (events == null || active != null) return
        val watcher = Watch()
        active = watcher
        if (runCatching { cm.registerDefaultNetworkCallback(watcher.default) }.isFailure) {
            watcher.publish()
            return
        }
        // registerNetworkCallback только наблюдает. requestNetwork мог бы
        // включить другой транспорт, поэтому он здесь не используется.
        runCatching {
            val request = NetworkRequest.Builder()
                .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                .addCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
                .build()
            cm.registerNetworkCallback(request, watcher.physical)
        }
        watcher.initial()
    }

    private fun stop() {
        val old = active ?: return
        active = null
        runCatching { cm.unregisterNetworkCallback(old.default) }
        runCatching { cm.unregisterNetworkCallback(old.physical) }
    }

    private fun NetworkCapabilities.facts(): NetworkFacts {
        val kind = LinkKind.classify(
            hasTransport(NetworkCapabilities.TRANSPORT_WIFI),
            hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR),
            hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET),
        )
        val unmetered = hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED) ||
            Build.VERSION.SDK_INT >= 30 && hasCapability(NetworkCapabilities.NET_CAPABILITY_TEMPORARILY_NOT_METERED)
        return NetworkFacts(kind, !unmetered)
    }

    private inner class Watch {
        private val model = NetworkSelection<Network>()
        private var last: NetworkFacts? = null

        fun publish() {
            val value = model.snapshot()
            if (value == last || active !== this) return
            last = value
            events?.success(mapOf("kind" to value.kind.wire, "metered" to value.metered))
        }

        // Начальное чтение выполняется при открытии экрана. В Android 7
        // после onAvailable не гарантировано быстрое onCapabilitiesChanged.
        fun initial() {
            runCatching {
                val network = cm.activeNetwork
                model.available(network)
                if (network != null) cm.getNetworkCapabilities(network)?.let {
                    model.changed(network, it.facts(), it.hasTransport(NetworkCapabilities.TRANSPORT_VPN))
                }
            }
            publish()
        }

        private fun dispatch(action: () -> Unit) {
            VpnState.main.post {
                if (active !== this) return@post
                action()
                publish()
            }
        }

        val default = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                VpnState.main.post {
                    if (active !== this@Watch) return@post
                    model.available(network)
                    // С Android 8 ждём переданные самой ОС параметры.
                    if (Build.VERSION.SDK_INT < 26) initial() else publish()
                }
            }

            override fun onCapabilitiesChanged(network: Network, caps: NetworkCapabilities) {
                val facts = caps.facts()
                val vpn = caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
                dispatch { model.changed(network, facts, vpn) }
            }

            override fun onLost(network: Network) = dispatch { model.lost(network) }
        }

        val physical = object : ConnectivityManager.NetworkCallback() {
            override fun onCapabilitiesChanged(network: Network, caps: NetworkCapabilities) {
                val link = if (caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) null else caps.facts()
                dispatch { model.candidate(network, link) }
            }

            override fun onLost(network: Network) = dispatch { model.candidate(network, null) }
        }
    }
}
