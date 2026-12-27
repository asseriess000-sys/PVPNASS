package online.pvpnass.client

import android.app.Service
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.Message
import android.os.Messenger
import android.os.ParcelFileDescriptor
import android.os.Process
import bridge.Bridge
import org.json.JSONObject
import java.util.concurrent.Executors

private const val MEASURE = 1
private const val CANCEL = 2

// В Xray 26.11.9 core.New меняет глобальные переменные dialer.go.
// В отдельном процессе замер не заменит DNS и цепочки выходов VPN.
// Только явное действие пользователя, никакого автозапуска или TUN.
class ProbeService : Service() {
    private val worker = Executors.newSingleThreadExecutor()
    @Volatile private var generation = 0L
    private val commands = Messenger(Handler(Looper.getMainLooper()) { msg ->
        val input = msg.obj as? ParcelFileDescriptor
        if (worker.isShutdown || msg.sendingUid != Process.myUid() || msg.what != MEASURE || msg.replyTo == null) {
            runCatching { input?.close() }
            if (msg.sendingUid == Process.myUid() && msg.what == CANCEL) cancel()
            return@Handler true
        }
        val ticket = generation
        // Message возвращается в пул сразу после handleMessage.
        val id = msg.arg1
        val geo = msg.data.getString("geo")
        val reply = msg.replyTo
        if (input != null) worker.execute {
            val ms = runCatching {
                val json = ParcelFileDescriptor.AutoCloseInputStream(input).bufferedReader().use {
                    if (ticket != generation) return@use null
                    JSONObject(it.readText())
                } ?: return@runCatching -1L
                Bridge.setAssets(GeoRuntime.probeDirectory(this, geo).path)
                if (ticket != generation) return@runCatching -1L
                Bridge.measureDelay(json.getString("config"), json.getString("tag"),
                    json.getString("method"), json.getString("service"), json.getString("mode"),
                    json.getBoolean("balanced"), json.getLong("samples"), json.getLong("timeout"))
            }.getOrDefault(-1L)
            if (ticket == generation) runCatching {
                reply.send(Message.obtain(null, MEASURE, id, ms.toInt()))
            }
        }
        true
    })

    override fun onBind(intent: Intent): IBinder = commands.binder

    private fun cancel() {
        generation++
        Bridge.cancelProbes()
    }

    override fun onDestroy() {
        cancel()
        worker.shutdown()
        super.onDestroy()
    }
}

// Клиент и очередь принадлежат окну. В Binder передаём только дескриптор
// анонимного канала, чтобы большой JSON не превысил лимит транзакции.
// Содержимое не записывается в файл, Intent, журнал или SharedPreferences.
internal class ProbeClient(private val context: Context) {
    private class Request(val id: Int, val args: Map<*, *>, val answer: (Long) -> Unit) {
        var geo: String? = null
    }
    private val main = VpnState.main
    private var nextId = 0
    private val queue = ArrayDeque<Request>()
    private var active: Request? = null
    private var remote: Messenger? = null
    private var binding: ServiceConnection? = null
    private var output: ParcelFileDescriptor.AutoCloseOutputStream? = null
    private val idle = Runnable { unbind() }
    private val timeout = Runnable {
        cancelActive()
        unbind()
        finish(-1L)
    }
    private val reply = Messenger(Handler(Looper.getMainLooper()) { result ->
        if (result.sendingUid == Process.myUid() && result.what == MEASURE &&
            result.arg1 == active?.id) finish(result.arg2.toLong())
        true
    })

    fun measure(args: Map<*, *>, answer: (Long) -> Unit) {
        queue.addLast(Request(++nextId, args, answer))
        if (active == null) next()
    }

    private fun next() {
        main.removeCallbacks(idle)
        val request = queue.removeFirstOrNull()
        if (request == null) {
            main.postDelayed(idle, 3000L)
            return
        }
        active = request
        val seconds = (request.args["timeout"] as? Number)?.toLong()?.coerceIn(1L, 20L) ?: 10L
        main.postDelayed(timeout, seconds * 1000L + 8000L)
        VpnState.probes.execute {
            // Геобазы обновляет только основной процесс.
            val ready = runCatching { request.geo = VpnState.assets(context) }.isSuccess
            main.post {
                if (active !== request) return@post
                if (!ready) finish(-1L)
                else if (remote != null) send(request)
                else bind()
            }
        }
    }

    private fun bind() {
        val connection = object : ServiceConnection {
            override fun onServiceConnected(name: ComponentName, binder: IBinder) {
                if (binding !== this) return
                remote = Messenger(binder)
                active?.let(::send)
            }
            override fun onServiceDisconnected(name: ComponentName) {
                if (binding !== this) return
                unbind()
                finish(-1L)
            }
            override fun onBindingDied(name: ComponentName) = onServiceDisconnected(name)
            override fun onNullBinding(name: ComponentName) = onServiceDisconnected(name)
        }
        binding = connection
        if (!runCatching {
                context.bindService(Intent(context, ProbeService::class.java), connection,
                    Context.BIND_AUTO_CREATE)
            }.getOrDefault(false)) {
            unbind()
            finish(-1L)
        }
    }

    private fun send(request: Request) {
        try {
            val pipe = ParcelFileDescriptor.createPipe()
            val writer = ParcelFileDescriptor.AutoCloseOutputStream(pipe[1])
            output = writer
            pipe[0].use { reader ->
                val msg = Message.obtain(null, MEASURE, request.id, 0, reader)
                msg.data.putString("geo", request.geo)
                msg.replyTo = reply
                checkNotNull(remote).send(msg)
            }
            VpnState.probes.execute {
                try {
                    writer.use {
                        it.write(JSONObject(request.args).toString().toByteArray())
                    }
                } catch (_: Exception) {
                    main.post { if (active === request) finish(-1L) }
                }
            }
        } catch (_: Exception) {
            unbind()
            finish(-1L)
        }
    }

    private fun finish(ms: Long) {
        val request = active ?: return
        main.removeCallbacks(timeout)
        active = null
        runCatching { output?.close() }
        output = null
        request.answer(ms)
        next()
    }

    private fun cancelActive() {
        if (active != null) runCatching { remote?.send(Message.obtain(null, CANCEL)) }
    }

    fun cancel() {
        cancelActive()
        while (queue.isNotEmpty()) queue.removeFirst().answer(-1L)
        finish(-1L)
        main.removeCallbacks(idle)
        unbind()
    }

    private fun unbind() {
        binding?.let { runCatching { context.unbindService(it) } }
        binding = null
        remote = null
    }
}
