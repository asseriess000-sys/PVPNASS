package online.pvpnass.client

import android.Manifest
import android.app.Activity
import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.ClipData
import android.content.ClipDescription
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.VpnService
import android.os.Build
import android.os.Bundle
import android.os.PersistableBundle
import android.os.SystemClock
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import java.util.UUID
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey

/** У этого входа нет перехода в Flutter, системных диалогов и запасного
 * запуска обычного приложения при отказе. Не журналируем сам Intent. */
class AutomationActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        try {
            if (savedInstanceState == null && intent.action == Intent.ACTION_VIEW &&
                intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0) {
                val raw = intent.dataString
                intent.data = null
                Automation.request(this, raw)
            }
        } catch (_: Exception) {
            // Например, устройство запретило запуск фоновой службы.
        } finally {
            finish()
        }
    }
}

internal object Automation {
    private const val alias = "pvpnass-automation-v1"
    private const val androidStore = "AndroidKeyStore"
    private const val clipboardTag = "online.pvpnass.automation"
    const val TICKET = "automationTicket"
    private data class Ticket(val id: String, val op: String, val expires: Long)
    private var ticket: Ticket? = null
    @Volatile private var generation = Any()
    @Volatile private var changing = false
    private var lastCopy: String? = null
    private var clearAt = 0L

    private fun store() = KeyStore.getInstance(androidStore).apply { load(null) }
    private fun key() = store().getKey(alias, null) as? SecretKey
    private fun prefs(c: Context) = c.getSharedPreferences(alias, Context.MODE_PRIVATE)
    private fun enabled(c: Context) = !changing && Build.VERSION.SDK_INT >= 29 &&
        prefs(c).getBoolean("enabled", false)

    // У явного Intent к MainActivity фильтр Android не проверяет хост.
    // Не оставляем такую ссылку в очереди app_links и не запускаем VPN.
    fun discardMisroutedCommand(intent: Intent) {
        val uri = intent.data ?: return
        if (uri.scheme.equals("pvpnass", true) && uri.host?.endsWith("_without_ui", true) == true) {
            intent.data = null
            intent.action = Intent.ACTION_VIEW
        }
    }

    // Сначала блокируем все команды. При ошибке смены ключа доступ закрыт.
    @Synchronized
    private fun change(c: Context, activate: Boolean) {
        check(Build.VERSION.SDK_INT >= 29)
        ticket = null
        val saved = prefs(c).edit().putBoolean("enabled", false).commit()
        store().deleteEntry(alias)
        check(saved)
        if (!activate) return
        val algorithm = KeyProperties.KEY_ALGORITHM_HMAC_SHA256
        KeyGenerator.getInstance(algorithm, androidStore).apply {
            init(KeyGenParameterSpec.Builder(alias,
                KeyProperties.PURPOSE_SIGN or KeyProperties.PURPOSE_VERIFY)
                .setDigests(KeyProperties.DIGEST_SHA256).setKeySize(256).build())
        }.generateKey()
        if (!prefs(c).edit().putBoolean("enabled", true).commit()) {
            prefs(c).edit().putBoolean("enabled", false).apply()
            store().deleteEntry(alias)
            error("storage")
        }
    }

    fun handle(activity: Activity, call: MethodCall, result: MethodChannel.Result) {
        val c = activity.applicationContext
        if (call.method == "automationState") return result.success(enabled(c))
        if (changing) return result.success(false)
        val active = enabled(c)
        val copy = call.method == "automationCopy"
        if (!copy) {
            when (call.method) {
                "automationEnable" -> if (active) return result.success(false)
                "automationRotate" -> if (!active) return result.success(false)
                "automationRevoke" -> if (!active) return result.success(true)
                else -> return result.notImplemented()
            }
            // Сразу запрещаем команды, не дожидаясь очереди службы и
            // операции удаления ключа. Уже выданная копия тоже устарела.
            changing = true
            generation = Any()
            clearOwnClip(c)
        }
        VpnState.worker.execute {
            val marker = generation
            val outcome = runCatching {
                if (copy) {
                    check(enabled(c))
                    AutomationPolicy.command(call.arguments as String, checkNotNull(key()))
                } else {
                    change(c, call.method != "automationRevoke")
                    null
                }
            }
            VpnState.main.post {
                if (!copy) changing = false
                if (!copy || outcome.isFailure) result.success(outcome.isSuccess)
                else result.success(runCatching {
                    check(marker === generation && activity.hasWindowFocus() && enabled(c))
                    copyCommand(c, checkNotNull(outcome.getOrNull()))
                }.isSuccess)
            }
        }
    }

    // Flutter получает только результат копирования. Фрагмент ссылки
    // не появляется в канале, БД, интерфейсе, журналах или резервной копии.
    private fun copyCommand(c: Context, value: String) {
        val tag = UUID.randomUUID().toString()
        val clip = ClipData.newPlainText("PVPNASS", value)
        clip.description.extras = PersistableBundle().apply {
            putBoolean(ClipDescription.EXTRA_IS_SENSITIVE, true)
            putString(clipboardTag, tag)
        }
        c.getSystemService(ClipboardManager::class.java).setPrimaryClip(clip)
        lastCopy = tag
        clearAt = SystemClock.elapsedRealtime() + 60_000
        VpnState.main.postDelayed({
            if (VpnState.visible && lastCopy == tag) clearExpiredClip(c)
        }, 60_000)
    }

    fun clearExpiredClip(c: Context) {
        if (lastCopy != null && SystemClock.elapsedRealtime() >= clearAt) clearOwnClip(c)
    }

    private fun clearOwnClip(c: Context) {
        val tag = lastCopy ?: return
        if (Build.VERSION.SDK_INT < 29) return
        runCatching {
            val clipboard = c.getSystemService(ClipboardManager::class.java)
            val description = clipboard.primaryClipDescription ?: return
            if (description.extras?.getString(clipboardTag) == tag) {
                clipboard.clearPrimaryClip()
            }
            lastCopy = null
        }
    }

    private fun allowed(c: Context): Boolean {
        if (VpnState.cleanup.failed || !enabled(c) || VpnState.pending != null) return false
        val lock = c.getSystemService(KeyguardManager::class.java)
        if (lock.isDeviceLocked || lock.isKeyguardLocked) return false
        val manager = c.getSystemService(NotificationManager::class.java)
        if (!manager.areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT >= 33 && c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)
            != PackageManager.PERMISSION_GRANTED) return false
        if (Build.VERSION.SDK_INT >= 26 &&
            manager.getNotificationChannel("vpn")?.importance == NotificationManager.IMPORTANCE_NONE) {
            return false
        }
        return true
    }

    private fun action(c: Context, op: String, protected: Boolean): String? =
        AutomationPolicy.action(op, VpnState.snapshot["phase"] as? String,
            VpnState.proxyOnly, allowed(c), LastSession.reusable(c), protected)?.takeIf {
            // Остановка собственной службы никогда не требует prepare.
            it == "stop" || VpnAdmission.canStart(c) && VpnService.prepare(c) == null
        }

    // Единственный внешний параметр — проверенная команда. В службу не
    // передаём ни её текст, ни Intent, ни дополнительные поля отправителя.
    @Synchronized
    fun request(c: Context, raw: String?) {
        val op = AutomationPolicy.verify(raw, enabled(c), ::key) ?: return
        val action = action(c, op, false) ?: return
        val id = UUID.randomUUID().toString()
        val intent = Intent(c, PvpnVpnService::class.java).setAction(action)
            .putExtra(TICKET, id).putExtra("stopEpoch", VpnState.stops.current)
        ticket = Ticket(id, op, SystemClock.elapsedRealtime() + 5_000)
        if (action == "stop") c.startService(intent) else c.startForegroundService(intent)
    }

    // Сверяем ещё раз непосредственно в службе. Там доступны флаги
    // Always-on и блокировки, которые нельзя надёжно узнать из Activity.
    @Synchronized
    fun consume(service: VpnService, intent: Intent): Boolean = runCatching {
        if (Build.VERSION.SDK_INT < 29) return false
        val t = ticket ?: return false
        if (intent.getStringExtra(TICKET) != t.id) return false
        ticket = null
        if (SystemClock.elapsedRealtime() > t.expires ||
            !VpnState.stops.accepts(intent.getLongExtra("stopEpoch", -1L))) return false
        val protected = intent.action == "stop" && (service.isAlwaysOn || service.isLockdownEnabled)
        action(service, t.op, protected) == intent.action && intent.action != null
    }.getOrDefault(false)
}
