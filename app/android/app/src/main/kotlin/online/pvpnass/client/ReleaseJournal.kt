package online.pvpnass.client

import android.content.Context
import android.net.VpnService
import java.io.File

/**
 * Фиксируем именно состояние, которое пользователь подтвердил. Изменение
 * профиля, защиты или ручная остановка требуют заново показать предупреждение.
 */
internal data class ReleaseSession(
    val active: Boolean, val node: Long, val proxy: Boolean, val profile: Boolean,
    val alwaysOn: Boolean?, val lockdown: Boolean?, val epoch: Long, val sequence: Long,
) {
    val token get() = listOf(active, node, proxy, profile, alwaysOn, lockdown, epoch, sequence).joinToString("|")

    fun describe() = mapOf("session" to token, "active" to active, "node" to node,
        "proxy" to proxy, "alwaysOn" to alwaysOn, "lockdown" to lockdown)

    companion object {
        fun capture(): ReleaseSession {
            val state = VpnState.snapshot
            val route = ReleaseHttp.route(state)
            ensureRelease(route != InstallPolicy.Route.BLOCKED, "busy")
            val active = route == InstallPolicy.Route.XRAY
            val node = (state["node"] as? Number)?.toLong() ?: -1
            val proxy = state["proxyOnly"] == true
            val protection = if (active && !proxy)
                runCatching { VpnState.protectionStatus?.invoke() }.getOrNull() else null
            return ReleaseSession(active, node, proxy, state["profile"] == true,
                protection?.get("alwaysOn") ?: state["alwaysOn"] as? Boolean,
                protection?.get("lockdown"), VpnState.stops.current,
                (state["sessionSeq"] as? Number)?.toLong() ?: 0L)
        }
    }
}

/**
 * Для завершения операции после замены APK хранится только локальный номер
 * профиля и контрольные отпечатки. Ссылок, путей и самого профиля здесь нет.
 */
internal object ReleaseJournal {
    private fun prefs(context: Context) =
        context.getSharedPreferences("release-operation", Context.MODE_PRIVATE)

    @Synchronized
    fun save(context: Context, id: String, archive: ReleaseArchive, session: ReleaseSession,
             fingerprint: String, beta: Boolean) {
        ensureRelease(InstallPolicy.fingerprint(fingerprint), "state")
        val stored = prefs(context).edit().clear()
            .putString("operation", id)
            .putLong("build", archive.build)
            .putString("version", archive.version)
            .putString("sha256", archive.digest)
            .putString("fingerprint", fingerprint)
            .putBoolean("beta", beta)
            .putBoolean("active", session.active)
            .putBoolean("profile", session.profile)
            .putLong("node", session.node)
            .putBoolean("proxy", session.proxy)
            .putString("alwaysOn", session.alwaysOn.toString())
            .putString("lockdown", session.lockdown.toString())
            .putLong("time", System.currentTimeMillis())
            .commit()
        ensureRelease(stored, "state")
    }

    @Synchronized
    fun clear(context: Context, id: String): Boolean {
        val p = prefs(context)
        return p.getString("operation", null) == id && p.edit().clear().commit()
    }

    @Synchronized
    fun stopped(context: Context, id: String) {
        val p = prefs(context)
        if (p.getString("operation", null) == id) p.edit().putBoolean("active", false).apply()
    }

    @Suppress("DEPRECATION")
    fun read(context: Context): Map<String, Any?>? {
        val p = prefs(context)
        val operation = p.getString("operation", null) ?: return null
        val current = context.packageManager.getPackageInfo(context.packageName, 0)
        val installed = current.buildNumber() == p.getLong("build", -1) &&
            ReleaseVersion.installed(current.versionName.orEmpty(), current.buildNumber()) ==
                p.getString("version", null) &&
            ReleaseArchive.sha256(File(context.applicationInfo.sourceDir)) == p.getString("sha256", null)
        val live = LastSession.prefs(context)
        val node = p.getLong("node", -1)
        val active = p.getBoolean("active", false)
        val proxy = p.getBoolean("proxy", false)
        val eligible = installed && active && !proxy && live.getBoolean("active", false) &&
            live.getLong("node", -1) == node && LastSession.reusable(context) &&
            System.currentTimeMillis() - p.getLong("time", 0) in 0L..900000L &&
            runCatching {
                VpnAdmission.canStart(context) && VpnService.prepare(context) == null
            }.getOrDefault(false)
        return mapOf(
            "operation" to operation, "installed" to installed,
            "fingerprint" to p.getString("fingerprint", null),
            "version" to p.getString("version", null),
            "beta" to p.getBoolean("beta", false), "node" to node,
            "profile" to if (p.contains("profile")) p.getBoolean("profile", false) else null,
            "active" to active, "eligible" to eligible, "proxy" to proxy,
        )
    }
}
