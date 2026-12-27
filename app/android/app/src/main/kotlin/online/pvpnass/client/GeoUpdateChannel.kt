package online.pvpnass.client

import android.content.Context
import bridge.Bridge
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

// Только команды экрана настроек. Ссылки, пути и контрольные суммы Flutter
// не передаёт. Предложение привязано к окну и проверенному сетевому пути.
internal class GeoUpdateChannel(private val app: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "pvpnass/geo-updates")
    private val main = VpnState.main
    private var current: Work? = null
    private var offered: Offer? = null
    private var attached = true

    internal data class Route(val phase: String, val session: Long, val epoch: Long, val generation: Long) {
        companion object {
            fun current() = VpnState.snapshot.let {
                Route(it["phase"] as String, it["sessionSeq"] as Long,
                    VpnState.stops.current, ReleaseHttp.generation())
            }
        }
    }

    private data class Offer(val pair: GeoPair, val route: Route)

    internal class Work {
        // 0 — в работе, 1 — отменено, 2 — точка записи выбора пройдена.
        private val state = AtomicInteger()
        @Volatile private var network: ReleaseHttp.Transfer? = null
        @Volatile var timeout = false
            private set
        val cancelled get() = state.get() == 1
        fun cancel(expired: Boolean = false): Boolean {
            if (!state.compareAndSet(0, 1)) return false
            timeout = expired
            network?.let(ReleaseHttp::cancelAsync)
            return true
        }
        fun commit() = ensureGeo(state.compareAndSet(0, 2), "cancel")

        private fun valid(route: Route) = !cancelled && Route.current() == route &&
            !VpnState.cleanup.failed && ReleaseHttp.route() != InstallPolicy.Route.BLOCKED

        fun <T> withNetwork(route: Route, plan: GeoPlan, block: (GeoDownload) -> T): T {
            fun active() = valid(route)
            ensureGeo(active(), "stale")
            return ReleaseHttp.Transfer(geo = true).use { transfer ->
                network = transfer
                try {
                    val reader = GeoDownload(
                        open = { step, url ->
                            try { transfer.open(step, url, plan.agent) }
                            catch (_: IOException) { throw GeoProblem("network") }
                        },
                        read = { step ->
                            try { transfer.read(step) }
                            catch (_: IOException) { throw GeoProblem("network") }
                        },
                        active = ::active,
                    )
                    block(reader)
                } finally {
                    network = null
                }
            }
        }

        fun check(reader: GeoDownload, route: Route): GeoPair {
            val pair = GeoPair.parse(Bridge.parseGeoRelease(reader.metadata())) ?: throw GeoProblem("invalid")
            ensureGeo(valid(route), "stale")
            return pair
        }

        fun install(c: Context, pair: GeoPair, transfer: GeoDownload, route: Route) {
            GeoRuntime.install(c, pair, transfer, active = { valid(route) }, commit = {
                ensureGeo(valid(route), "stale")
                commit()
            })
        }
    }

    init {
        channel.setMethodCallHandler { call, result ->
            val method = call.method
            if (method == "cancel") {
                result.success(current?.cancel() ?: false)
                return@setMethodCallHandler
            }
            if (method !in setOf("status", "check", "install", "restore", "reset", "schedule", "agent")) {
                result.notImplemented()
                return@setMethodCallHandler
            }
            if (current != null) {
                result.error("busy", null, null)
                return@setMethodCallHandler
            }
            val tag = call.arguments as? String
            val correct = when (method) {
                "install", "restore", "reset" -> tag != null && Regex("[0-9]{14}").matches(tag)
                "schedule" -> (call.arguments as? Int) in GeoPlan.choices
                "agent" -> call.arguments is Boolean
                else -> call.arguments == null
            }
            if (!correct) {
                result.error("invalid", null, null)
                return@setMethodCallHandler
            }
            val work = Work()
            val route = Route.current()
            val proposal = offered
            if (method != "status") {
                offered = null
                GeoJob.cancelActive()
            }
            val timer = Runnable { work.cancel(expired = true) }
            current = work
            main.postDelayed(timer, if (method == "install") 180_000 else 40_000)
            // Можно прочесть состояние и отключить расписание даже во время
            // длительной фоновой загрузки. Изменения проходят по одной очереди.
            val queue = if (method == "status") VpnState.probes else worker
            queue.execute {
                var offer: Offer? = null
                var value: Map<String, Any?>? = null
                var error: String? = null
                try {
                    ensureGeo(!work.cancelled, "cancel")
                    when (method) {
                        "check" -> work.withNetwork(route, GeoJob.manual(app)) { reader ->
                            offer = Offer(work.check(reader, route), route)
                        }
                        "install" -> {
                            val item = proposal ?: throw GeoProblem("stale")
                            ensureGeo(item.pair.tag == tag && item.route == route, "stale")
                            work.withNetwork(route, GeoJob.manual(app)) { transfer ->
                                work.install(app, item.pair, transfer, route)
                            }
                        }
                        "restore", "reset" -> GeoRuntime.restore(app, checkNotNull(tag),
                            reset = method == "reset", commit = {
                                work.commit()
                                GeoJob.schedule(app, 0)
                            })
                        "schedule" -> {
                            work.commit()
                            GeoJob.schedule(app, call.arguments as Int)
                        }
                        "agent" -> {
                            work.commit()
                            GeoJob.setAgent(app, call.arguments as Boolean)
                        }
                    }
                    value = GeoRuntime.status(app, offer?.pair) + GeoJob.status(app)
                } catch (e: GeoProblem) {
                    error = e.code
                } catch (_: IOException) {
                    error = if (method == "check") "network" else "storage"
                } catch (_: Exception) {
                    error = "network"
                }
                main.post {
                    main.removeCallbacks(timer)
                    if (attached && current === work) {
                        current = null
                        val failure = when {
                            work.timeout -> "network"
                            work.cancelled -> "cancel"
                            else -> error
                        }
                        if (failure != null) result.error(failure, null, null)
                        else {
                            if (method == "check") offered = offer
                            result.success(value)
                        }
                    }
                }
            }
        }
    }

    fun detach() {
        attached = false
        current?.cancel()
        current = null
        offered = null
        channel.setMethodCallHandler(null)
    }

    companion object {
        // Общая очередь для всех окон исключает две записи в incoming.
        internal val worker = ThreadPoolExecutor(1, 1, 15, TimeUnit.SECONDS,
            LinkedBlockingQueue()).apply { allowCoreThreadTimeOut(true) }
    }
}
