package online.pvpnass.client

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.os.Process
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.InputStream
import java.util.concurrent.ArrayBlockingQueue
import java.util.concurrent.Executors
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

/** Только явно выбранный пользователем документ. Не запрашиваем доступ
 * к галерее, не сохраняем URI, имя и исходный файл. */
internal class LocalDocumentChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) {
    private class Ticket(val id: Int, val kind: LocalDocumentKind, result: MethodChannel.Result) {
        val code = nextCode()
        val signal = CancellationSignal()
        val cancelled = AtomicBoolean()
        var answer: MethodChannel.Result? = result
        var choosing = true
        @Volatile var input: InputStream? = null
        var reader: LocalDocumentReader? = null
    }

    private val app = activity.applicationContext
    private val channel = MethodChannel(messenger, "pvpnass/documents")
    private val main = Handler(Looper.getMainLooper())
    private var current: Ticket? = null
    private val timeout = Runnable { current?.let { end(it, "timeout") } }

    init {
        channel.setMethodCallHandler { call, result ->
            val id = call.argument<Int>("id")
            val task = current
            when (call.method) {
                "open" -> {
                    val kind = LocalDocumentKind.parse(call.argument<String>("kind"))
                    if (kind == null || id == null || id <= 0) result.error("invalid", null, null)
                    else if (task != null) result.error("busy", null, null)
                    else pick(Ticket(id, kind, result))
                }
                "read" -> {
                    if (task == null || task.id != id) result.success(null)
                    else if (task.answer != null || task.reader == null) result.error("busy", null, null)
                    else {
                        task.answer = result
                        run(task) { checkNotNull(task.reader).read { task.cancelled.get() } }
                    }
                }
                "cancel" -> {
                    if (task != null && id == task.id) end(task)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun pick(task: Ticket) {
        current = task
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("*/*")
            .putExtra(Intent.EXTRA_ALLOW_MULTIPLE, false)
            .putExtra(Intent.EXTRA_MIME_TYPES, task.kind.types())
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        try {
            activity.startActivityForResult(intent, task.code)
        } catch (_: RuntimeException) {
            end(task, "unavailable")
        }
    }

    fun result(code: Int, result: Int, data: Intent?): Boolean {
        val task = current?.takeIf { it.code == code && it.choosing } ?: return false
        task.choosing = false
        if (result != Activity.RESULT_OK || data == null) {
            end(task)
            return true
        }
        val uri = runCatching {
            val value = checkNotNull(data.data)
            val clip = data.clipData
            require(clip == null || clip.itemCount == 1 && clip.getItemAt(0).uri == value &&
                clip.getItemAt(0).intent == null)
            require(data.flags and Intent.FLAG_GRANT_READ_URI_PERMISSION != 0)
            value
        }.getOrNull()
        if (uri == null) end(task, "invalid")
        else run(task) { open(task, uri) }
        return true
    }

    @Suppress("DEPRECATION")
    private fun open(task: Ticket, uri: Uri): Long {
        task.signal.throwIfCanceled()
        val authority = checkNotNull(StickerSharePolicy.provider(uri.toString(), app.packageName))
        require(authority == uri.authority)
        val uid = Process.myUid()
        require(app.checkUriPermission(uri, Process.myPid(), uid, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            == PackageManager.PERMISSION_GRANTED)
        val provider = checkNotNull(app.packageManager.resolveContentProvider(authority, 0))
        require(provider.applicationInfo.uid != uid)
        val resolver = app.contentResolver
        val mime = checkNotNull(resolver.getType(uri)).substringBefore(';').trim().lowercase()
        require(task.kind.accepts(mime))
        task.signal.throwIfCanceled()
        val descriptor = checkNotNull(resolver.openAssetFileDescriptor(uri, "r", task.signal))
        try {
            val size = descriptor.length
            if (size > task.kind.limit) throw LocalDocumentTooLarge()
            val stream = descriptor.createInputStream()
            task.input = stream
            check(!task.cancelled.get())
            task.reader = LocalDocumentReader(task.kind, mime, stream, size)
            return size
        } catch (failure: Exception) {
            runCatching { descriptor.close() }
            throw failure
        }
    }

    private fun arm() {
        main.removeCallbacks(timeout)
        main.postDelayed(timeout, 25_000)
    }

    private fun run(task: Ticket, action: () -> Any) {
        arm()
        try {
            worker.execute {
                val value = runCatching(action)
                main.post {
                    if (current !== task) return@post
                    val failure = value.exceptionOrNull()
                    if (failure != null) {
                        end(task, if (failure is LocalDocumentTooLarge) "tooLarge" else "invalid")
                    } else {
                        val result = task.answer
                        task.answer = null
                        arm()
                        result?.success(value.getOrNull())
                    }
                }
            }
        } catch (_: RuntimeException) {
            end(task, "busy")
        }
    }

    private fun end(task: Ticket, error: String? = null) {
        if (current !== task) return
        current = null
        main.removeCallbacks(timeout)
        task.cancelled.set(true)
        if (!task.choosing) closer.execute {
            runCatching { task.input?.close() }
            runCatching { task.signal.cancel() }
        }
        val answer = task.answer
        task.answer = null
        if (error == null) answer?.success(null) else answer?.error(error, null, null)
    }

    fun onStop() {
        // Пока открыт системный выбор, наше окно закономерно находится в фоне.
        current?.takeUnless { it.choosing }?.let { end(it) }
    }

    fun detach() {
        current?.let { end(it) }
        channel.setMethodCallHandler(null)
    }

    companion object {
        private var next = 0x3900
        @Synchronized private fun nextCode(): Int {
            if (next >= 0x5000) next = 0x3900
            return next++
        }
        private val worker = ThreadPoolExecutor(
            0, 1, 15, TimeUnit.SECONDS, ArrayBlockingQueue(1),
            ThreadPoolExecutor.AbortPolicy()
        )
        private val closer = Executors.newSingleThreadExecutor()
    }
}
