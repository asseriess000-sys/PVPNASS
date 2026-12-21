package online.pvpnass.client

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.system.Os
import android.system.OsConstants
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import java.io.File
import java.io.InputStream
import java.util.concurrent.Executors

/**
 * Проверяем только два встроенных файла и распакованные копии текущего APK.
 * Не вызываем VpnState.assets(), не занимаем очередь ядра и не меняем его файлы.
 */
internal class GeoDataChannel(context: Context, messenger: BinaryMessenger) :
    EventChannel.StreamHandler {
    private val app = context.applicationContext
    private val main = Handler(Looper.getMainLooper())
    private val channel = EventChannel(messenger, "pvpnass/geodata")
    private val worker = Executors.newSingleThreadExecutor { task ->
        Thread(task, "pvpnass-geo-check").apply { isDaemon = true }
    }
    @Volatile private var current: Any? = null

    init {
        channel.setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
        if (arguments != null) {
            sink.error("invalid", null, null)
            sink.endOfStream()
            return
        }
        val ticket = Any()
        current = ticket
        fun active() = current === ticket
        worker.execute {
            fun post(action: () -> Unit) {
                if (active()) main.post { if (active()) action() }
            }
            try {
                for (runtime in listOf(false, true)) {
                    val ready = !runtime || prepared()
                    for (name in listOf("geoip.dat", "geosite.dat")) {
                        if (!active()) return@execute
                        fun send(state: String, bytes: Int = 0, sha: String? = null) {
                            post {
                                sink.success(mapOf(
                                    "file" to name,
                                    "runtime" to runtime,
                                    "state" to state,
                                    "bytes" to bytes,
                                    "sha" to sha
                                ))
                            }
                        }
                        if (!ready) {
                            send("pending")
                            continue
                        }
                        try {
                            send("reading")
                            val result = open(name, runtime).use {
                                GeoDigest.read(it, ::active) { count -> send("reading", count) }
                            } ?: return@execute
                            send("complete", result.bytes, result.sha)
                        } catch (_: Exception) {
                            send("failed")
                        }
                    }
                }
            } catch (_: Exception) {
                post { sink.error("unavailable", null, null) }
            } finally {
                post { sink.endOfStream() }
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun prepared(): Boolean {
        val revision = app.packageManager.getPackageInfo(app.packageName, 0).lastUpdateTime
        return LastSession.prefs(app).getLong("geo.updated", -1) == revision
    }

    private fun open(name: String, runtime: Boolean): InputStream {
        if (!runtime) return app.assets.open(name)
        val root = File(app.noBackupFilesDir, "geo")
        check(OsConstants.S_ISDIR(Os.lstat(root.path).st_mode))
        val file = File(root, name)
        val stat = Os.lstat(file.path)
        check(OsConstants.S_ISREG(stat.st_mode) && stat.st_size <= GeoDigest.maxBytes)
        return file.inputStream()
    }

    override fun onCancel(arguments: Any?) {
        current = null
    }

    fun detach() {
        current = null
        channel.setStreamHandler(null)
        worker.shutdownNow()
    }
}
