package online.pvpnass.client

import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.os.Build
import android.os.SystemClock
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit

/**
 * Установщик не останавливает VPN. Отклонение, «Позже» и отмена системного
 * окна сохраняют текущую сессию. Только Android при фактической замене пакета
 * вправе завершить его процесс. Восстановление сверяется с журналом.
 */
internal object ReleaseInstaller {
    private class Request(val activity: MainActivity, val args: Map<*, *>,
                          val result: MethodChannel.Result) {
        val operation = SystemClock.elapsedRealtimeNanos().toString()
        val prompt = ReleasePrompt(activity)
        val useSystem = args["system"] == true
        @Volatile var id = -1
        @Volatile var manual = false
        @Volatile var changedChannel = false
        @Volatile var committed = false
        var checking = false
        var externalSession: ReleaseSession? = null
        val external get() = externalSession != null
        var confirmationSession: ReleaseSession? = null
        val prompted get() = confirmationSession != null
        val timeout = Runnable { finish(this, false, "timeout", keep = external || committed) }
    }

    private val worker = ThreadPoolExecutor(1, 1, 15, TimeUnit.SECONDS,
        LinkedBlockingQueue<Runnable>()).apply { allowCoreThreadTimeOut(true) }
    @Volatile private var pending: Request? = null
    val installing get() = pending != null
    @Volatile private var beta: Boolean? = null

    // Уведомления могут быть выключены. Выбор канала всё равно нужен,
    // пока другое окно ждёт разрешения на установку. Обратная смена
    // канала не возобновляет отозванное подтверждение.
    fun selectChannel(enabled: Boolean) {
        beta = enabled
        pending?.let { if ((it.args["beta"] == true) != enabled) it.changedChannel = true }
    }

    private fun matchesChannel(args: Map<*, *>): Boolean =
        beta?.let { it == (args["beta"] == true) } ?: true

    fun manualStop() {
        val request = pending ?: return
        request.manual = true
        worker.execute { ReleaseJournal.stopped(request.activity, request.operation) }
    }

    fun handle(activity: MainActivity, call: MethodCall, result: MethodChannel.Result) {
        val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any>()
        val context = activity.applicationContext
        if (call.method == "installUpdate") {
            if (pending != null || args["confirmed"] != true) {
                result.error("busy", null, null)
                return
            }
            val request = Request(activity, args, result)
            request.changedChannel = !matchesChannel(args)
            pending = request
            ReserveHealth.interrupt()
            VpnState.main.postDelayed(request.timeout, 5 * 60 * 1000L)
            verify(request, requestAccess = true)
            return
        }
        worker.execute {
            try {
                val value: Any? = when (call.method) {
                    "releaseSpace" -> ReleaseArchive.checkSpace(context,
                        (args["size"] as? Number)?.toLong() ?: 0).let { true }
                    "releasePrepare" -> {
                        val archive = ReleaseArchive.verify(context, args)
                        ensureRelease(matchesChannel(args), "channel")
                        val session = ReleaseSession.capture()
                        session.describe() + mapOf("access" to archive.needsAccess, "build" to archive.build)
                    }
                    "releaseHandled" -> ReleaseJournal.clear(context, args["operation"] as? String ?: "")
                    "releaseReport" -> if (pending != null) mapOf("waiting" to true)
                        else ReleaseJournal.read(context)
                    else -> throw ReleaseProblem("state")
                }
                VpnState.main.post { result.success(value) }
            } catch (e: Exception) {
                VpnState.main.post { result.error((e as? ReleaseProblem)?.reason ?: "state", null, null) }
            }
        }
    }

    fun onActivityResult(activity: MainActivity, code: Int, result: Int): Boolean {
        val request = pending ?: return false
        when (request.prompt.take(activity, code)) {
            null -> return false
            // Состояние права проверяем повторно через PackageManager.
            ReleasePrompt.Step.ACCESS -> verify(request, requestAccess = false)
            ReleasePrompt.Step.INSTALL -> when (result) {
                Activity.RESULT_OK -> finish(request, true)
                Activity.RESULT_CANCELED -> cancelled(request)
                else -> finish(request, false)
            }
        }
        return true
    }

    private fun cancelled(request: Request) {
        // Произвольный отказ до открытия системного диалога не означает,
        // что пользователь подтверждал установку и потерял подключение.
        val before = request.externalSession ?: request.confirmationSession
            ?: return finish(request, null)
        if (request.changedChannel || !matchesChannel(request.args)) return finish(request, null)
        val state = VpnState.currentSnapshot()
        val idle = VpnState.background == null && !VpnState.cleanup.failed &&
            ReleaseHttp.route(state) == InstallPolicy.Route.PLATFORM
        if (!InstallPolicy.offerReconnect(active = before.active && !before.proxy && before.node > 0,
                manual = request.manual, idle = idle, epoch = before.epoch, sequence = before.sequence,
                state = state)) return finish(request, null)

        // Отмена завершает установку и удаляет журнал. Для восстановления
        // нужно отдельное согласие в текущем окне.
        finish(request, null, "release_stopped", details = mapOf(
            "active" to true, "node" to before.node, "stopEpoch" to before.epoch,
            "profile" to before.profile,
            "sessionSeq" to before.sequence, "fingerprint" to request.args["fingerprint"],
            "beta" to request.args["beta"]))
    }

    private fun session(request: Request): ReleaseSession {
        ensureRelease(!request.changedChannel && matchesChannel(request.args), "channel")
        val session = ReleaseSession.capture()
        ensureRelease(pending === request && !request.manual &&
            request.args["session"] == session.token, "busy")
        return session
    }

    @Suppress("DEPRECATION")
    private fun verify(request: Request, requestAccess: Boolean) {
        if (request.checking) return
        request.checking = true
        worker.execute {
            val activity = request.activity
            val context = activity.applicationContext
            try {
                // Проверяем повторно после подтверждения и возврата из настроек.
                val archive = ReleaseArchive.verify(context, request.args)
                ensureRelease(archive.build == (request.args["build"] as? Number)?.toLong(), "version")
                val confirmed = session(request)
                // Даже переход в настройки Android может завершить процесс.
                // При повторном запуске журнал не разрешает повторить установку.
                ReleaseJournal.save(context, request.operation, archive, confirmed,
                    request.args["fingerprint"] as? String ?: throw ReleaseProblem("state"),
                    request.args["beta"] == true)
                session(request)
                if (archive.needsAccess) {
                    ensureRelease(requestAccess, "access")
                    VpnState.main.post {
                        if (pending !== request) return@post
                        request.checking = false
                        try {
                            session(request)
                            activity.startActivityForResult(ReleaseArchive.accessIntent(activity),
                                request.prompt.begin(ReleasePrompt.Step.ACCESS))
                        } catch (e: Exception) {
                            finish(request, false, (e as? ReleaseProblem)?.reason ?: "access")
                        }
                    }
                    return@execute
                }
                // HyperOS надёжнее обрабатывает обычный системный установщик.
                val preferFile = InstallPolicy.preferFileInstaller(Build.MANUFACTURER, Build.BRAND,
                    Build.VERSION.SDK_INT, canOpenSession = true)
                if (request.useSystem || preferFile && archive.install != null) {
                    val view = archive.install ?: throw ReleaseProblem("handler")
                    VpnState.main.post { openInstaller(request, view) }
                } else openSession(request, archive)
            } catch (e: Exception) {
                VpnState.main.post { finish(request, false, (e as? ReleaseProblem)?.reason ?: "state") }
            }
        }
    }

    private fun openSession(request: Request, archive: ReleaseArchive) {
        val context = request.activity.applicationContext
        val installer = context.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(context.packageName)
        params.setSize(archive.file.length())
        if (Build.VERSION.SDK_INT >= 31) {
            params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_REQUIRED)
        }
        var id = -1
        try {
            id = installer.createSession(params)
            request.id = id
            installer.openSession(id).use { session ->
                session.openWrite("base.apk", 0, archive.file.length()).use { output ->
                    archive.file.inputStream().use { input -> input.copyTo(output, 65536) }
                    session.fsync(output)
                }
                // Android добавляет статус к Intent. Адресат указан явно,
                // недоступен другим приложениям, сверяем также сеанс и операцию.
                val intent = Intent(context, UpdateReceiver::class.java).setPackage(context.packageName)
                    .putExtra("operation", request.operation)
                val mutable = if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0
                val reply = PendingIntent.getBroadcast(context, id, intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or mutable)
                this.session(request)
                request.committed = true
                session.commit(reply.intentSender)
            }
        } catch (e: Exception) {
            if (id >= 0) runCatching { installer.abandonSession(id) }
            VpnState.main.post {
                when (e) {
                    is ReleaseProblem -> finish(request, false, e.reason)
                    is java.io.IOException -> finish(request, false, "storage")
                    else -> failed(request)
                }
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun openInstaller(request: Request, view: Intent) {
        if (pending !== request || request.external) return
        val activity = request.activity
        if (activity.isFinishing || activity.isDestroyed) {
            finish(request, false, "handler")
            return
        }
        try {
            request.externalSession = session(request)
            activity.startActivityForResult(view, request.prompt.begin(ReleasePrompt.Step.INSTALL))
        } catch (e: Exception) { finish(request, false, (e as? ReleaseProblem)?.reason ?: "handler") }
    }

    @Suppress("DEPRECATION")
    fun status(intent: Intent) {
        val request = pending ?: return
        if (request.external || request.id < 0 ||
            intent.getStringExtra("operation") != request.operation ||
            intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1) != request.id) return
        when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                if (request.prompted) return
                try {
                    val before = session(request)
                    val confirm = checkNotNull(intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT))
                    request.activity.startActivity(confirm)
                    request.confirmationSession = before
                } catch (e: Exception) {
                    abandon(request)
                    finish(request, false, (e as? ReleaseProblem)?.reason ?: "handler")
                }
            }
            PackageInstaller.STATUS_SUCCESS -> finish(request, true)
            PackageInstaller.STATUS_FAILURE_ABORTED -> cancelled(request)
            PackageInstaller.STATUS_FAILURE_STORAGE -> finish(request, false, "space")
            PackageInstaller.STATUS_FAILURE_BLOCKED -> finish(request, false, "access")
            PackageInstaller.STATUS_FAILURE_INVALID -> finish(request, false, "archive")
            PackageInstaller.STATUS_FAILURE_INCOMPATIBLE -> finish(request, false, "abi")
            PackageInstaller.STATUS_FAILURE_CONFLICT -> finish(request, false, "signature")
            else -> failed(request)
        }
    }

    private fun abandon(request: Request) {
        if (request.id >= 0) worker.execute {
            runCatching { request.activity.packageManager.packageInstaller.abandonSession(request.id) }
        }
    }

    private fun failed(request: Request) {
        val offer = !request.useSystem && InstallPolicy.offerSystemInstaller(
            verified = true, request.prompted, request.external)
        finish(request, false, if (offer) "system_installer" else "handler")
    }

    fun detach(activity: MainActivity) {
        pending?.takeIf { it.activity === activity }?.let {
            finish(it, false, "interrupted", keep = it.external || it.committed)
        }
    }

    private fun finish(request: Request, success: Boolean?, problem: String? = null,
                       keep: Boolean = success == true, details: Map<String, Any?>? = null) {
        if (pending !== request) return
        request.prompt.cancel()
        pending = null
        VpnState.main.removeCallbacks(request.timeout)
        if (!keep) worker.execute { ReleaseJournal.clear(request.activity, request.operation) }
        if (problem != null) request.result.error(problem, null, details)
        else request.result.success(success)
    }
}

class UpdateFileProvider : FileProvider()

class UpdateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) = ReleaseInstaller.status(intent)
}
