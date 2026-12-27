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
 * Проверяем встроенные файлы и рабочий комплект, выбранный Android.
 * Не вызываем VpnState.assets(), не занимаем очередь ядра и не меняем его файлы.
 */
internal class GeoDataChannel(context: Context, messenger: BinaryMessenger) :
    EventChannel.StreamHandler {
    private val app = context.applicationContext
    private val main = Handler(Looper.getMainLooper())
    private val channel = EventChannel(messenger, "pvpnass/geodata")
    private val updates = GeoUpdateChannel(app, messenger)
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
                    val chosen = if (runtime) GeoRuntime.copy(app) else null
                    for (name in listOf("geoip.dat", "geosite.dat")) {
                        if (!active()) return@execute
                        val expected = chosen?.release?.file(name)
                        fun send(state: String, bytes: Int = 0, sha: String? = null) {
                            post {
                                sink.success(mapOf(
                                    "file" to name,
                                    "runtime" to runtime,
                                    "state" to state,
                                    "bytes" to bytes,
                                    "sha" to sha,
                                    "tag" to chosen?.release?.tag,
                                    "expectedBytes" to expected?.bytes,
                                    "expectedSha" to expected?.sha
                                ))
                            }
                        }
                        if (chosen?.ready == false) {
                            send("pending")
                            continue
                        }
                        try {
                            send("reading")
                            val result = open(name, chosen).use {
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

    private fun open(name: String, chosen: GeoRuntime.Copy?): InputStream {
        if (chosen == null) return app.assets.open(name)
        val root = chosen.directory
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
        updates.detach()
        channel.setStreamHandler(null)
        worker.shutdownNow()
    }
}
