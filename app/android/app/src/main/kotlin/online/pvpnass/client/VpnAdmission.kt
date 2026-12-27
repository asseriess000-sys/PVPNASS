package online.pvpnass.client

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities

internal object VpnAdmission {
    // Не опрашиваем сеть по таймеру. Снимок нужен непосредственно перед
    // prepare(), которое само может отозвать действующее разрешение, и
    // повторно перед созданием интерфейса после всех системных диалогов.
    @Suppress("DEPRECATION")
    fun canStart(context: Context): Boolean {
        val manager = context.getSystemService(ConnectivityManager::class.java) ?: return false
        return VpnAdmissionPolicy.canStart(
            active = { manager.activeNetwork },
            visible = { manager.allNetworks.toList() },
            vpn = { manager.getNetworkCapabilities(it)?.hasTransport(NetworkCapabilities.TRANSPORT_VPN) },
        )
    }
}
