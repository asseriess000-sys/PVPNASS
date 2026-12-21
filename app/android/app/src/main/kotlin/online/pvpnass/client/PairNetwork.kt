package online.pvpnass.client

import android.content.Context
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import io.flutter.plugin.common.MethodChannel
import java.net.Inet4Address
import java.util.concurrent.ArrayBlockingQueue
import java.util.concurrent.RejectedExecutionException
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit

/** Только разовый снимок по действию в интерфейсе. Не запрашиваем сеть,
 * не сканируем соседей, не меняем маршруты и не читаем SSID. */
internal object PairNetwork {
    // Уточнение адресов и таблицы маршрутов обращается к нескольким
    // системным службам. Не задерживаем кадр интерфейса при повторной сверке.
    private val worker = ThreadPoolExecutor(0, 1, 10, TimeUnit.SECONDS, ArrayBlockingQueue(2))

    private fun ownVpn() = VpnState.active && !VpnState.proxyOnly

    fun read(context: Context, args: Any?, result: MethodChannel.Result) {
        val app = context.applicationContext
        try {
            worker.execute {
                val value = try {
                    snapshot(app, args)
                } catch (_: Exception) {
                    null
                }
                result.success(value)
            }
        } catch (_: RejectedExecutionException) {
            result.success(null)
        }
    }

    @Suppress("DEPRECATION")
    private fun snapshot(context: Context, args: Any?): Map<String, Any>? {
        if (ownVpn()) return null
        val cm = context.getSystemService(ConnectivityManager::class.java) ?: return null
        val network = cm.activeNetwork ?: return null
        val caps = cm.getNetworkCapabilities(network) ?: return null
        val kind = LinkKind.classify(
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI),
            caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR),
            caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET),
        )
        if (kind != LinkKind.WIFI && kind != LinkKind.ETHERNET) return null
        // VPN может исключать само приложение. Тогда activeNetwork укажет
        // на физическую сеть даже при действующем системном туннеле.
        val vpn = !caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN) ||
            caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN) ||
            cm.allNetworks.any {
                cm.getNetworkCapabilities(it)?.hasTransport(NetworkCapabilities.TRANSPORT_VPN) == true
            }
        if (vpn) return null
        val links = cm.getLinkProperties(network) ?: return null
        val hosts = links.linkAddresses.mapNotNull { address ->
            val ip = (address.address as? Inet4Address)?.hostAddress ?: return@mapNotNull null
            ip to address.prefixLength
        }
        val gateways = links.routes.mapNotNull { (it.gateway as? Inet4Address)?.hostAddress }.toSet()
        val tv = context.resources.configuration.uiMode and Configuration.UI_MODE_TYPE_MASK ==
            Configuration.UI_MODE_TYPE_TELEVISION ||
            context.packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK)
        val facts = PairNetworkPolicy(network.networkHandle, kind, ownVpn(), hosts, gateways, tv)
        return facts.reply(args, cm.activeNetwork?.networkHandle)
    }
}
