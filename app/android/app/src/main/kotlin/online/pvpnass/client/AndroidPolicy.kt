package online.pvpnass.client

import android.content.Context
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.VpnService
import android.os.Build
import bridge.Bridge
import org.json.JSONObject
import java.net.NetworkInterface

internal class SwitchRequest(
    val profile: JSONObject,
    val previous: Long,
    val session: Long,
    val epoch: Long,
    val restore: Boolean,
    val validateOnly: Boolean,
    val deadline: Long,
    val plan: SwitchArm? = null,
)

internal class SwitchArm(
    val revision: Long,
    val wifiMinutes: Int,
    val recover: Boolean,
    val expires: Long,
)

// Один набор проверок при выборе сервера и при восстановлении из плитки.
// Пустой список allow означает весь телефон, поэтому такой профиль отклоняем.
internal class AndroidPolicy private constructor(
    val mtu: Int,
    val automatic: Boolean,
    val mode: String,
    val apps: List<String>,
    val routes: RoutePlan,
) {
    // Учитываем и локальный DNS, которого нет в списке паролей прокси.
    // Сам пароль в отпечаток не входит: автоматические пароли одноразовые.
    @Suppress("DEPRECATION")
    fun settings(c: Context, r: JSONObject, effective: Int,
                 alwaysOn: Boolean?, lockdown: Boolean?): TunnelSettings {
        val inputs = JSONObject(r.getString("config")).getJSONArray("inbounds")
        val ports = mutableMapOf<String, Int>()
        for (i in 0 until inputs.length()) {
            val inbound = inputs.getJSONObject(i)
            val protocol = inbound.getString("protocol")
            if (protocol == "tun") continue
            require(protocol in setOf("socks", "http", "dokodemo-door"))
            require(inbound.getString("listen") == "127.0.0.1")
            require(ports.put(protocol, inbound.getInt("port")) == null)
        }
        val identities = apps.associateWith { c.packageManager.getApplicationInfo(it, 0).uid }
        return TunnelSettings(mode, identities, effective, automatic, r.optBoolean("metered"),
            r.optBoolean("wake"), r.optBoolean("screenStop"), alwaysOn, lockdown, ports, routes)
    }

    companion object {
        fun autoMtu(c: Context): Int = runCatching {
            val cm = c.getSystemService(ConnectivityManager::class.java)
            val network = cm.activeNetwork ?: return@runCatching 1280
            val caps = cm.getNetworkCapabilities(network) ?: return@runCatching 1280
            if (caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) return@runCatching 1280
            val link = cm.getLinkProperties(network) ?: return@runCatching 1280
            val physical = link.interfaceName?.let { name ->
                runCatching { NetworkInterface.getByName(name)?.mtu }.getOrNull()
            }
            val reported = if (Build.VERSION.SDK_INT >= 29) link.mtu else null
            if (cm.activeNetwork == network) tunnelMtu(reported, physical) else 1280
        }.getOrDefault(1280)

        fun from(r: JSONObject, own: String, locked: Boolean = false): AndroidPolicy {
            val ids = r.getJSONArray("packages")
            val apps = List(ids.length()) { ids.getString(it) }
            val mtu = r.optInt("mtu", 1500)
            val automatic = r.optBoolean("autoMtu")
            val mode = r.getString("mode")
            require(validPolicy(mtu, mode, apps, own, automatic))
            require(!r.optBoolean("wake") || !r.optBoolean("screenStop"))
            validateLimits(r)
            val raw = if (r.has("excludedRoutes")) r.getJSONArray("excludedRoutes") else null
            require((raw?.length() ?: 0) <= 32)
            val routes = RoutePlan.build(List(raw?.length() ?: 0) { raw!!.getString(it) },
                r.optBoolean("excludeLan"), Build.VERSION.SDK_INT, locked)
            return AndroidPolicy(mtu, automatic, mode, apps, routes)
        }

        private fun validateLimits(r: JSONObject) {
            require(r.optInt("memoryLimit") in setOf(0, 40, 60, 80, 100, 150))
            require(r.optInt("tcpLimit") in 0..65535 && r.optInt("udpLimit") in 0..65535)
        }

        fun configure(r: JSONObject) {
            validateLimits(r)
            require(Bridge.configureSession(r.optLong("memoryLimit"), r.optLong("tcpLimit"),
                r.optLong("udpLimit")))
        }

        // Нулевой порт означает, что вход отключён. Оба порта могут
        // использовать одну пару, однако каждому нужна своя проверка.
        fun proxyAccess(raw: String): Map<String, Any>? {
            if (raw.isEmpty()) return null
            val access = JSONObject(raw)
            return buildMap<String, Any> {
                // Привязываем подтверждение раздачи к открытому сеансу
                // даже при повторном использовании ручного имени и пароля.
                put("session", android.os.SystemClock.elapsedRealtimeNanos())
                for (port in listOf("socksPort", "httpPort")) {
                    val number = access.get(port)
                    if (number != 0) put(port, number)
                }
                for (name in listOf("user", "password", "httpUser", "httpPassword")) {
                    if (access.has(name)) put(name, access.get(name))
                }
            }.also { require(SharePolicy.authenticated(it)) }
        }

        // Пока предыдущий VPN работает, читаем конфиг без core.New, портов
        // или второго TUN. Текст исключения может содержать секреты профиля.
        @Suppress("DEPRECATION")
        fun validate(c: Context, r: JSONObject): String? = try {
            if (r.optString("mode") == "proxy") {
                if (prepareProxy(c, r) == null) "unsupportedProfile" else null
            } else {
                val policy = from(r, c.packageName)
                for (id in policy.apps) c.packageManager.getApplicationInfo(id, 0)
                VpnState.assets(c)
                when {
                    !VpnAdmission.canStart(c) -> "otherVpn"
                    VpnService.prepare(c) != null -> "permissionDenied"
                    Bridge.prepareVpn(r.getString("config"), policy.mtu.toLong(),
                        policy.mtu.toLong()) == null -> "unsupportedProfile"
                    else -> null
                }
            }
        } catch (_: PackageManager.NameNotFoundException) {
            "appMissing"
        } catch (_: IllegalArgumentException) {
            "unsupportedProfile"
        } catch (_: org.json.JSONException) {
            "unsupportedProfile"
        } catch (_: Exception) {
            "connectionFailed"
        }

        fun prepareProxy(c: Context, r: JSONObject, starting: Boolean = false): bridge.ProxyProfile? {
            if (r.optString("mode") != "proxy" || r.optJSONArray("packages")?.length() != 0) return null
            validateLimits(r)
            if (r.optBoolean("autoMtu") || r.optBoolean("excludeLan") ||
                r.optBoolean("wake") || r.optBoolean("screenStop") ||
                (r.optJSONArray("excludedRoutes")?.length() ?: 0) != 0) return null
            VpnState.assets(c, starting = starting)
            return Bridge.prepareProxy(r.getString("config"))
        }
    }
}
