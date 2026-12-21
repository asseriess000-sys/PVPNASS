package online.pvpnass.client

import android.app.Application
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.TetheringInterface
import android.net.TetheringManager
import android.os.Build
import java.net.Inet4Address
import java.net.InetAddress
import java.net.NetworkInterface
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

// Приложение не включает точку доступа. Для разрешённого адреса шлюза
// должна существовать единственная активная локальная сеть телефона.
internal data class Hotspot(
    val name: String, val index: Int, val address: InetAddress, val prefix: Int,
    val upstream: String, val addresses: Set<InetAddress>,
) {
    companion object {
        @Suppress("DEPRECATION")
        fun resolve(cm: ConnectivityManager, network: Network, gateway: String): Hotspot? {
            if (!SharePolicy.privateHost(gateway) || cm.activeNetwork != network) return null
            val caps = cm.getNetworkCapabilities(network) ?: return null
            if (!caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN) ||
                !caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) ||
                caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) return null
            val mobile = caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)
            if (!mobile && !caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) return null
            val upstream = cm.getLinkProperties(network) ?: return null
            val iface = upstream.interfaceName ?: return null
            val known = cm.allNetworks.mapNotNull { cm.getLinkProperties(it)?.interfaceName }.toSet() + iface
            val candidates = NetworkInterface.getNetworkInterfaces()?.toList().orEmpty().filter {
                SharePolicy.hotspotCandidate(it.name, mobile, known, Build.VERSION.SDK_INT) &&
                    it.index > 0 && it.isUp && !it.isLoopback && !it.isPointToPoint
            }.flatMap { item ->
                item.interfaceAddresses.mapNotNull {
                    if (it.address is Inet4Address && it.address.hostAddress == gateway) {
                        Hotspot(item.name, item.index, it.address, it.networkPrefixLength.toInt(), iface,
                            upstream.linkAddresses.map { link -> link.address }.toSet())
                    } else null
                }
            }
            return candidates.singleOrNull()
        }
    }
}

// Отдельный класс не загружается на старых SDK. Первая сверка до bind,
// далее закрытие при выключении раздачи даже с той же мобильной сетью.
@android.annotation.TargetApi(36)
internal class HotspotWatch(
    private val app: Application, private val name: String, private val lost: () -> Unit,
) : TetheringManager.TetheringEventCallback {
    private val manager = app.getSystemService(TetheringManager::class.java)
    private val ready = CountDownLatch(1)
    @Volatile private var permitted = false

    override fun onTetheredInterfacesChanged(interfaces: Set<TetheringInterface>) {
        permitted = interfaces.any { it.type == TetheringManager.TETHERING_WIFI && it.getInterface() == name }
        ready.countDown()
        if (!permitted) lost()
    }

    fun start() {
        manager.registerTetheringEventCallback(app.mainExecutor, this)
        check(ready.await(2, TimeUnit.SECONDS) && permitted)
    }

    fun close() = manager.unregisterTetheringEventCallback(this)
}
