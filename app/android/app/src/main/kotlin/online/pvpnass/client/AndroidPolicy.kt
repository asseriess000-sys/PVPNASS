package online.pvpnass.client

import android.content.Context
import android.content.pm.PackageManager
import android.net.VpnService
import bridge.Bridge
import org.json.JSONObject

// Один набор проверок при выборе сервера и при восстановлении из плитки.
// Пустой список allow означает весь телефон, поэтому такой профиль отклоняем.
internal class AndroidPolicy private constructor(
    val mtu: Int,
    val mode: String,
    val apps: List<String>,
) {
    companion object {
        fun from(r: JSONObject, own: String): AndroidPolicy {
            val ids = r.getJSONArray("packages")
            val apps = List(ids.length()) { ids.getString(it) }
            val mtu = r.optInt("mtu", 1500)
            val mode = r.getString("mode")
            require(validPolicy(mtu, mode, apps, own))
            return AndroidPolicy(mtu, mode, apps)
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
                    VpnService.prepare(c) != null -> "permissionDenied"
                    Bridge.prepare(r.getString("config")) == null -> "unsupportedProfile"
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

        fun prepareProxy(c: Context, r: JSONObject): bridge.ProxyProfile? {
            if (r.optString("mode") != "proxy" || r.optJSONArray("packages")?.length() != 0) return null
            VpnState.assets(c)
            return Bridge.prepareProxy(r.getString("config"))
        }
    }
}
