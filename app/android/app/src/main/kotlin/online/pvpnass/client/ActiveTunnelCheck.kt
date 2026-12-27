package online.pvpnass.client

import bridge.ActiveCheck
import bridge.Bridge
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ArrayBlockingQueue
import java.util.concurrent.RejectedExecutionException
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit

/** Собственная короткая задача на открытом экране. Не занимает поток
 * управления VPN и не запускает службу проверки остальных серверов. */
internal class ActiveTunnelCheck {
    private class Ticket(val request: ActiveCheckRequest, val result: MethodChannel.Result) {
        @Volatile var check: ActiveCheck? = null
    }
    @Volatile private var pending: Ticket? = null
    @Volatile private var visible = false

    fun onVisible(value: Boolean) {
        visible = value
        if (!value) cancel()
    }

    fun cancel() {
        val task = pending ?: return
        pending = null
        runCatching { task.check?.cancel() }
        task.result.success(ActiveCheckRequest.FAILED)
    }

    private fun current(task: Ticket) =
        visible && pending === task && task.request.matches(VpnState.snapshot)

    fun start(arguments: Any?, result: MethodChannel.Result) {
        val state = VpnState.snapshot
        val request = ActiveCheckRequest.parse(arguments, state)
        if (request == null || !visible || pending != null) {
            result.success(if (request == null) ActiveCheckRequest.rejection(arguments, state)
                else ActiveCheckRequest.FAILED)
            return
        }
        val task = Ticket(request, result)
        pending = task
        try {
            executor.execute {
                val ms = runCatching {
                    if (!current(task)) return@runCatching ActiveCheckRequest.INACTIVE
                    val check = Bridge.prepareActive(request.service, request.timeout.toLong())
                        ?: return@runCatching ActiveCheckRequest.INACTIVE
                    task.check = check
                    try {
                        if (current(task)) check.run() else ActiveCheckRequest.INACTIVE
                    } finally {
                        check.cancel()
                    }
                }.getOrDefault(ActiveCheckRequest.FAILED)
                VpnState.main.post {
                    if (pending === task) {
                        val valid = current(task)
                        pending = null
                        if (valid && !VpnState.proxyOnly && ms != ActiveCheckRequest.INACTIVE) {
                            AndroidBackground.events.record(when {
                                ms > 0L -> BackgroundEvent.CHECK_OK
                                ms == -2L -> BackgroundEvent.CHECK_DIRECT
                                ms == -3L -> BackgroundEvent.CHECK_BLOCKED
                                else -> BackgroundEvent.CHECK_FAILED
                            })
                        }
                        task.result.success(if (valid) ms else ActiveCheckRequest.INACTIVE)
                    }
                }
            }
        } catch (_: RejectedExecutionException) {
            cancel()
        }
    }

    companion object {
        private val executor = ThreadPoolExecutor(
            0, 1, 15, TimeUnit.SECONDS, ArrayBlockingQueue(1),
            ThreadPoolExecutor.AbortPolicy()
        )
    }
}
