package online.pvpnass.client

import android.os.SystemClock
import bridge.ActiveCheck
import bridge.Bridge
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong

/** Одна проверка на открытом экране. Все решения и чтение TUN проходят
 * в очереди службы, ожидание HTTPS не задерживает ручную остановку. */
internal object ReserveHealth {
    @Volatile var sample: (() -> ReserveFrame?)? = null
    @Volatile private var current: Task? = null
    private val changes = AtomicLong()
    val conditions get() = changes.get()
    val updating get() = ReleaseInstaller.installing || ReleaseHttp.transferring

    private class Task(val owner: MainActivity, val request: ReserveCheckRequest,
                       val result: MethodChannel.Result) {
        val version = conditions
        val started = SystemClock.elapsedRealtime()
        val answered = AtomicBoolean()
        @Volatile var probe: ActiveCheck? = null
        lateinit var trial: ReserveTrial

        fun reply(answer: String) {
            if (answered.compareAndSet(false, true)) {
                VpnState.main.post { result.success(answer) }
            }
        }
    }

    fun valid(frame: ReserveFrame) = frame.conditions == conditions && !updating && VpnState.visible

    fun interrupt() {
        changes.incrementAndGet()
        current?.let { finish(it, "cancelled") }
    }

    // Уведомление из VpnState под его блокировкой. Отмена Go выполняется
    // позднее в очереди службы и относится только к старому заданию.
    fun sessionChanged() {
        val previous = current ?: return
        VpnState.worker.execute { finish(previous, "cancelled") }
    }

    fun cancel(owner: MainActivity, id: Any? = null) {
        val task = current ?: return
        if (owner === task.owner && (id == null || (id as? Number)?.toLong() == task.request.key.id)) {
            finish(task, "cancelled")
        }
    }

    private fun finish(task: Task, answer: String) {
        synchronized(this) {
            if (task !== current) return
            current = null
        }
        runCatching { task.probe?.cancel() }
        task.reply(answer)
    }

    private fun frame(task: Task) = if (task !== current || task.version != conditions ||
        !VpnState.visible || updating) null else runCatching { sample?.invoke() }.getOrNull()

    fun start(owner: MainActivity, args: Any?, result: MethodChannel.Result) {
        val request = ReserveCheckRequest.parse(args)
        if (request == null || owner.isFinishing || owner.isDestroyed || !owner.hasWindowFocus() ||
            !VpnState.visible || updating) {
            result.success("unknown")
            return
        }
        val task = Task(owner, request, result)
        synchronized(this) {
            if (current != null) {
                result.success("unknown")
                return
            }
            current = task
        }
        VpnState.worker.execute {
            val initial = frame(task) ?: return@execute finish(task, "unknown")
            task.trial = ReserveTrial(request, initial, task.started)
            advance(task, task.trial.observe(initial, SystemClock.elapsedRealtime()))
        }
    }

    private fun advance(task: Task, stage: CheckStage) {
        if (current !== task) return
        when (stage) {
            CheckStage.WAIT -> VpnState.worker.schedule({
                if (current === task) {
                    advance(task, task.trial.observe(frame(task), SystemClock.elapsedRealtime()))
                }
            }, 1, TimeUnit.SECONDS)
            CheckStage.PROBE -> probe(task)
            CheckStage.VERIFIED -> {
                task.reply("verified")
                VpnState.worker.schedule({ finish(task, "cancelled") }, 5, TimeUnit.SECONDS)
            }
            CheckStage.REPLY -> finish(task, "reply")
            CheckStage.NO_TRAFFIC -> finish(task, "noTraffic")
            CheckStage.UNKNOWN -> finish(task, "unknown")
            else -> finish(task, "cancelled")
        }
    }

    private fun ready(task: Task): Boolean {
        val frame = task.trial.initial
        val state = VpnState.snapshot
        return current === task && valid(frame) && frame.route == ReleaseHttp.generation() &&
            frame.revision == VpnState.plans.revision && VpnState.stops.accepts(frame.epoch) &&
            state["node"] == frame.node && state["sessionSeq"] == frame.session &&
            state["phase"] == "connected" && ReleaseHttp.route(state) == InstallPolicy.Route.XRAY &&
            SystemClock.elapsedRealtime() - task.started <= 20_000L + task.request.timeout * 2_000L
    }

    private fun probe(task: Task) {
        val service = task.trial.service
        VpnState.probes.execute {
            var ms = -1L
            var route = 0L
            runCatching {
                if (!ready(task)) return@runCatching
                val check = Bridge.prepareActive(service, task.request.timeout.toLong())
                    ?: return@runCatching
                task.probe = check
                try {
                    if (ready(task)) {
                        ms = check.run()
                        route = check.failedRoute()
                    }
                } finally {
                    check.cancel()
                    task.probe = null
                }
            }
            VpnState.worker.execute {
                if (current === task) {
                    advance(task, task.trial.result(frame(task), SystemClock.elapsedRealtime(), ms, route))
                }
            }
        }
    }

    // Вызывается в очереди службы после повторной подготовки профиля.
    // Ознакомительный ответ во Flutter не даёт разрешения другому сеансу.
    fun claim(key: ReserveProof): ReserveFrame? {
        val task = current ?: return null
        if (!task.answered.get() || key != task.request.key) return null
        val latest = frame(task)
        synchronized(this) {
            if (task !== current) return null
            current = null
            return latest?.takeIf { task.trial.claim(key, it, SystemClock.elapsedRealtime()) && valid(it) }
        }
    }
}
