package online.pvpnass.client

import android.app.Activity
import android.app.PendingIntent
import android.content.ClipData
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodChannel
import java.io.File

// Вызывается только с экрана обновления. Входящие ссылки и фоновый
// планировщик могут открыть приложение, но не могут передать ему APK.
internal object ReleaseInstaller {
    const val ACCESS = 403
    const val CONFIRM = 404
    private class Request(val activity: MainActivity, val file: File,
                          val result: MethodChannel.Result, val useSystem: Boolean) {
        @Volatile var id = -1
        @Volatile var verified = false
        var step = "access"
        var checking = false
        var external = false
        var prompted = false
        val timeout = Runnable { finish(this, false) }
    }

    @Volatile private var pending: Request? = null

    // В журнал попадают только имя этапа и тип ошибки без путей и Intent.
    private fun report(request: Request, error: Exception) {
        android.util.Log.w("PVPNASS-Update", "${request.step}: ${error.javaClass.simpleName}")
    }

    @Suppress("DEPRECATION")
    fun begin(activity: MainActivity, path: String?, useSystem: Boolean, result: MethodChannel.Result) {
        if (pending != null || path == null || VpnState.active) {
            result.success(false)
            return
        }
        val request = Request(activity, File(path), result, useSystem)
        pending = request
        VpnState.main.postDelayed(request.timeout, 5 * 60 * 1000L)
        try {
            if (Build.VERSION.SDK_INT >= 26 && !activity.packageManager.canRequestPackageInstalls()) {
                activity.startActivityForResult(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:${activity.packageName}")), ACCESS)
            } else resume(activity)
        } catch (e: Exception) { report(request, e); finish(request, false) }
    }

    fun resume(activity: MainActivity) {
        val request = pending?.takeIf { it.activity === activity && it.id == -1 } ?: return
        if (VpnState.active || (Build.VERSION.SDK_INT >= 26 &&
                !activity.packageManager.canRequestPackageInstalls())) {
            finish(request, false)
            return
        }
        if (request.checking) return
        request.checking = true
        VpnState.probes.execute {
            try {
                stage(request)
            } catch (e: Exception) {
                report(request, e)
                VpnState.main.post { failed(request) }
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun stage(request: Request) {
        request.step = "cache"
        val context = request.activity.applicationContext
        val file = request.file.canonicalFile
        val folder = checkNotNull(file.parentFile)
        check(folder.parentFile == File(context.cacheDir, "pvpnass-updates").canonicalFile &&
            folder.name.startsWith("stage-") && file.name.startsWith("PVPNASS-") &&
            file.extension == "apk" && file.length() in 1L..134217728L)
        val pm = context.packageManager
        val pkg = context.packageName
        val flags = if (Build.VERSION.SDK_INT >= 28) PackageManager.GET_SIGNING_CERTIFICATES
                    else PackageManager.GET_SIGNATURES
        request.step = "archive"
        val current = pm.getPackageInfo(pkg, flags)
        val next = checkNotNull(pm.getPackageArchiveInfo(file.path, flags))
        request.step = "version"
        check(next.packageName == pkg && next.versionCode > current.versionCode)
        fun signers(info: android.content.pm.PackageInfo) = if (Build.VERSION.SDK_INT >= 28)
            info.signingInfo?.apkContentsSigners?.toSet() else info.signatures?.toSet()
        request.step = "signature"
        val trusted = checkNotNull(signers(current))
        check(trusted.isNotEmpty() && trusted == signers(next))

        // HyperOS может подтвердить подпись, но отклонить самоустановку
        // без диалога (-115). Показываем системный запрос до создания сессии.
        request.step = "policy"
        request.verified = true
        val canAuto = Build.VERSION.SDK_INT >= 31 &&
            pm.checkPermission(android.Manifest.permission.UPDATE_PACKAGES_WITHOUT_USER_ACTION, pkg) ==
                PackageManager.PERMISSION_GRANTED
        if (request.useSystem || InstallPolicy.preferConfirmation(
                Build.MANUFACTURER, Build.BRAND, Build.VERSION.SDK_INT, canAuto)) {
            VpnState.main.post { openInstaller(request) }
            return
        }

        request.step = "session"
        val installer = pm.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(pkg)
        params.setSize(file.length())
        if (Build.VERSION.SDK_INT >= 31) {
            params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
        }
        val id = installer.createSession(params)
        try {
            installer.openSession(id).use { session ->
                session.openWrite("base.apk", 0, file.length()).use { output ->
                    file.inputStream().use { input -> input.copyTo(output, 65536) }
                    session.fsync(output)
                }
                // Система добавляет статус к Intent. Адресат задан явно и
                // закрыт от других приложений, сверяем также номер сеанса.
                val intent = Intent(context, UpdateReceiver::class.java).setPackage(pkg)
                val mutable = if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0
                val reply = PendingIntent.getBroadcast(context, id, intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or mutable)
                check(pending === request && !VpnState.active)
                request.id = id
                session.commit(reply.intentSender)
            }
        } catch (e: Exception) {
            runCatching { installer.abandonSession(id) }
            throw e
        }
    }

    @Suppress("DEPRECATION")
    private fun openInstaller(request: Request) {
        if (pending !== request || request.external) return
        val activity = request.activity
        if (VpnState.active || activity.isFinishing || activity.isDestroyed) {
            finish(request, false)
            return
        }
        try {
            request.step = "uri"
            val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.updates", request.file)
            val view = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                clipData = ClipData.newRawUri("APK", uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                putExtra(Intent.EXTRA_RETURN_RESULT, true)
            }
            // Выдаём доступ к одному файлу только системному установщику.
            request.step = "handler"
            val pm = activity.packageManager
            val flags = PackageManager.MATCH_DEFAULT_ONLY or PackageManager.MATCH_SYSTEM_ONLY
            val handler = pm.resolveActivity(view, flags)?.activityInfo
                ?: pm.queryIntentActivities(view, flags).singleOrNull()?.activityInfo
            view.setPackage(checkNotNull(handler).packageName)
            request.step = "open"
            request.external = true
            activity.startActivityForResult(view, CONFIRM)
            android.util.Log.i("PVPNASS-Update", "system installer requested")
        } catch (e: Exception) { report(request, e); finish(request, false) }
    }

    fun confirmed(activity: MainActivity, result: Int) {
        val request = pending?.takeIf { it.activity === activity && it.external } ?: return
        android.util.Log.i("PVPNASS-Update", "system result $result")
        when {
            result == Activity.RESULT_OK -> finish(request, true)
            result == Activity.RESULT_CANCELED -> finish(request, null)
            else -> finish(request, false)
        }
    }

    @Suppress("DEPRECATION")
    fun status(intent: Intent) {
        val request = pending ?: return
        if (request.external || request.id < 0 ||
            intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1) != request.id) return
        when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                try {
                    val confirm = checkNotNull(intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT))
                    request.activity.startActivity(confirm)
                    request.prompted = true
                } catch (_: Exception) { failed(request) }
            }
            PackageInstaller.STATUS_SUCCESS -> finish(request, true)
            PackageInstaller.STATUS_FAILURE_ABORTED -> {
                if (request.prompted) finish(request, null) else failed(request)
            }
            else -> failed(request)
        }
    }

    private fun failed(request: Request) {
        val offer = !request.useSystem && InstallPolicy.offerSystemInstaller(
            request.verified, request.prompted, request.external)
        finish(request, false, offer)
    }

    fun detach(activity: MainActivity) {
        pending?.takeIf { it.activity === activity }?.let { finish(it, false) }
    }

    private fun finish(request: Request, success: Boolean?, offer: Boolean = false) {
        if (pending !== request) return
        pending = null
        VpnState.main.removeCallbacks(request.timeout)
        if (success == false) android.util.Log.w("PVPNASS-Update", "failed at ${request.step}")
        if (offer) request.result.error("system_installer", null, null)
        else request.result.success(success)
    }
}

class UpdateFileProvider : FileProvider()

class UpdateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) = ReleaseInstaller.status(intent)
}
