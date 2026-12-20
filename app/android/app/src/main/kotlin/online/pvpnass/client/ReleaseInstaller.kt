package online.pvpnass.client

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.plugin.common.MethodChannel
import java.io.File

// Вызывается только с экрана обновления. Входящие ссылки и фоновый
// планировщик могут открыть приложение, но не могут передать ему APK.
internal object ReleaseInstaller {
    const val ACCESS = 403
    private class Request(val activity: MainActivity, val file: File,
                          val result: MethodChannel.Result) {
        @Volatile var id = -1
        val timeout = Runnable { finish(this, false) }
    }

    @Volatile private var pending: Request? = null

    @Suppress("DEPRECATION")
    fun begin(activity: MainActivity, path: String?, result: MethodChannel.Result) {
        if (pending != null || path == null || VpnState.active) {
            result.success(false)
            return
        }
        val request = Request(activity, File(path), result)
        pending = request
        VpnState.main.postDelayed(request.timeout, 5 * 60 * 1000L)
        try {
            if (Build.VERSION.SDK_INT >= 26 && !activity.packageManager.canRequestPackageInstalls()) {
                activity.startActivityForResult(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:${activity.packageName}")), ACCESS)
            } else resume(activity)
        } catch (_: Exception) { finish(request, false) }
    }

    fun resume(activity: MainActivity) {
        val request = pending?.takeIf { it.activity === activity && it.id == -1 } ?: return
        if (VpnState.active || (Build.VERSION.SDK_INT >= 26 &&
                !activity.packageManager.canRequestPackageInstalls())) {
            finish(request, false)
            return
        }
        VpnState.probes.execute {
            try {
                stage(request)
            } catch (_: Exception) {
                VpnState.main.post { finish(request, false) }
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun stage(request: Request) {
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
        val current = pm.getPackageInfo(pkg, flags)
        val next = checkNotNull(pm.getPackageArchiveInfo(file.path, flags))
        check(next.packageName == pkg && next.versionCode > current.versionCode)
        fun signers(info: android.content.pm.PackageInfo) = if (Build.VERSION.SDK_INT >= 28)
            info.signingInfo?.apkContentsSigners?.toSet() else info.signatures?.toSet()
        val trusted = checkNotNull(signers(current))
        check(trusted.isNotEmpty() && trusted == signers(next))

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
    fun status(intent: Intent) {
        val request = pending ?: return
        if (request.id < 0 ||
            intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1) != request.id) return
        when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                try {
                    val confirm = checkNotNull(intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT))
                    request.activity.startActivity(confirm)
                } catch (_: Exception) { finish(request, false) }
            }
            PackageInstaller.STATUS_SUCCESS -> finish(request, true)
            else -> finish(request, false)
        }
    }

    fun detach(activity: MainActivity) {
        pending?.takeIf { it.activity === activity }?.let { finish(it, false) }
    }

    private fun finish(request: Request, success: Boolean) {
        if (pending !== request) return
        pending = null
        VpnState.main.removeCallbacks(request.timeout)
        request.result.success(success)
    }
}

class UpdateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) = ReleaseInstaller.status(intent)
}
