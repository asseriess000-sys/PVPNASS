package online.pvpnass.client

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.os.PersistableBundle
import android.os.UserManager
import android.provider.Settings
import com.github.dart_lang.jni.JniPlugin
import com.github.dart_lang.jni_flutter.JniFlutterPlugin
import com.it_nomads.fluttersecurestorage.FlutterSecureStoragePlugin
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * По запросу владельца Android запускает одно задание без окна и без VPN.
 * Движок окна используем повторно. При его отсутствии запускаем только
 * отдельную точку Dart с теми же проверками, что в открытом приложении.
 */
class SubscriptionJob : JobService() {
    companion object {
        private const val CHANNEL = "pvpnass/subscription-jobs"
        private const val FIRST = 17603
        private const val SECOND = 17604
        private const val LIMIT = 150_000L
        private const val STOP_GRACE = 5_000L
        private var live: Run? = null
        private var window: MethodChannel? = null
        private var manual = false

        internal fun attach(
            context: Context,
            messenger: BinaryMessenger,
            preview: Boolean,
        ): MethodChannel {
            val channel = MethodChannel(messenger, CHANNEL)
            val app = context.applicationContext
            window = channel
            manual = preview
            live?.stop()
            channel.setMethodCallHandler { call, result ->
                if (window !== channel) {
                    result.error("unavailable", null, null)
                    return@setMethodCallHandler
                }
                val run = live
                when (call.method) {
                    "join" -> {
                        if (run?.cold == true) {
                            run.waiters.add(result)
                            run.stop()
                        } else result.success(null)
                    }
                    "schedule" -> {
                        val plan = SubscriptionPlan.read(call.arguments)
                        if (plan == null || manual) result.success(false)
                        else if (run != null) {
                            run.replacement = plan
                            if (plan.due == 0L || plan.unmetered != run.plan.unmetered) {
                                run.stop()
                            }
                            result.success(true)
                        } else result.success(schedule(app, plan))
                    }
                    else -> if (run?.channel === channel) run.handle(call, result)
                            else result.success(false)
                }
            }
            return channel
        }

        internal fun detach(channel: MethodChannel?) {
            channel?.setMethodCallHandler(null)
            if (channel == null || channel !== window) return
            window = null
            manual = false
            live?.takeIf { it.channel === channel }?.finish(null)
        }

        internal fun vpnStarted() {
            live?.stop()
        }

        // Не заменяем выполняющееся задание тем же id. Сначала резервируем
        // следующий запуск, затем завершаем старый. При ошибке ОС повторит
        // старый по своей политике ожидания.
        private fun schedule(c: Context, plan: SubscriptionPlan, running: Int? = null): Boolean {
            return try {
                val jobs = c.getSystemService(JobScheduler::class.java)
                val now = System.currentTimeMillis()
                val id = if (running == FIRST) SECOND else FIRST
                val other = if (id == FIRST) SECOND else FIRST
                if (plan.due == 0L) {
                    if (running != id) jobs.cancel(id)
                    if (running != other) jobs.cancel(other)
                    return true
                }
                if (running == null) {
                    for (n in listOf(FIRST, SECOND)) {
                        val old = jobs.getPendingJob(n)?.extras ?: continue
                        if (plan.same(read(old), now)) return true
                    }
                }
                val extras = PersistableBundle().apply {
                    putLong("due", plan.due)
                    putBoolean("unmetered", plan.unmetered)
                }
                val job = JobInfo.Builder(id, ComponentName(c, SubscriptionJob::class.java))
                    .setPersisted(true)
                    .setMinimumLatency(plan.delay(now))
                    .setRequiredNetworkType(
                        if (plan.unmetered) JobInfo.NETWORK_TYPE_UNMETERED
                        else JobInfo.NETWORK_TYPE_ANY
                    )
                    .setBackoffCriteria(SubscriptionPlan.RETRY_MS, JobInfo.BACKOFF_POLICY_LINEAR)
                    .setExtras(extras)
                if (Build.VERSION.SDK_INT >= 26) job.setRequiresBatteryNotLow(true)
                if (jobs.schedule(job.build()) != JobScheduler.RESULT_SUCCESS) return false
                if (other != running) jobs.cancel(other)
                true
            } catch (_: Exception) {
                false
            }
        }

        private fun read(e: PersistableBundle) =
            SubscriptionPlan(e.getLong("due"), e.getBoolean("unmetered"))

        private fun idle(): Boolean {
            val state = VpnState.snapshot
            return SubscriptionPlan.permits(state["phase"], state["error"], VpnState.pending != null)
        }
    }

    override fun onStartJob(params: JobParameters): Boolean {
        if (live != null || params.jobId !in FIRST..SECOND) return false
        val run = Run(params, read(params.extras), window)
        live = run
        // Сразу вернуть управление JobScheduler. Загрузка Flutter выполняется
        // асинхронно, сами сетевые запросы и SQLite выполняются вне main.
        VpnState.main.post { run.begin() }
        return true
    }

    override fun onStopJob(params: JobParameters): Boolean {
        val run = live?.takeIf { it.params.jobId == params.jobId } ?: return false
        run.systemStopped = true
        run.stop()
        return run.replacement == null
    }

    private inner class Run(
        val params: JobParameters,
        val plan: SubscriptionPlan,
        host: MethodChannel?,
    ) {
        val cold = host == null
        var channel: MethodChannel? = host
        var replacement: SubscriptionPlan? = null
        var systemStopped = false
        val waiters = mutableListOf<MethodChannel.Result>()
        private val app = applicationContext
        private val manager = getSystemService(ConnectivityManager::class.java)
        private var stopped = false
        private var requireUnmetered = false
        private var engine: FlutterEngine? = null
        private var http: SubscriptionChannel? = null
        private val timeout = Runnable { stop() }
        private val deadline = Runnable { finish(null) }
        private var network: ConnectivityManager.NetworkCallback? = null

        private fun allowed(): Boolean {
            if (live !== this || stopped || manual || !idle() ||
                (cold && window != null) || (!cold && window !== channel)) return false
            return runCatching {
                if (!getSystemService(UserManager::class.java).isUserUnlocked) return false
                val caps = manager.getNetworkCapabilities(manager.activeNetwork) ?: return false
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) &&
                    caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) &&
                    plan.networkPermitted(requireUnmetered, manager.isActiveNetworkMetered)
            }.getOrDefault(false)
        }

        fun begin() {
            if (live !== this) return
            if (plan.due > System.currentTimeMillis()) return finish(plan)
            if (plan.due <= 0L || !allowed()) return finish(null)
            VpnState.main.postDelayed(timeout, LIMIT)
            try {
                val watcher = object : ConnectivityManager.NetworkCallback() {
                    private fun changed() {
                        VpnState.main.post { if (live === this@Run && !allowed()) stop() }
                    }
                    override fun onLost(network: Network) = changed()
                    override fun onCapabilitiesChanged(network: Network, caps: NetworkCapabilities) = changed()
                }
                manager.registerDefaultNetworkCallback(watcher)
                network = watcher
                if (!cold) {
                    channel!!.invokeMethod("run", null, object : MethodChannel.Result {
                        override fun success(result: Any?) = finish(SubscriptionPlan.read(result))
                        override fun error(code: String, message: String?, details: Any?) = finish(null)
                        override fun notImplemented() = finish(null)
                    })
                    return
                }
                val loader = FlutterInjector.instance().flutterLoader()
                loader.startInitialization(app)
                loader.ensureInitializationCompleteAsync(app, null, VpnState.main) {
                    if (!allowed()) finish(null)
                    else startEngine(loader.findAppBundlePath())
                }
            } catch (_: Exception) {
                finish(null)
            }
        }

        private fun startEngine(bundle: String) {
            try {
                // Регистрация всех плагинов запустила бы обработчики UI и медиа.
                val flutter = FlutterEngine(app, emptyArray(), false)
                engine = flutter
                // path_provider_android на холодном старте нужны и загрузчик
                // dartjni, и контекст приложения, зарегистрированный после него.
                flutter.plugins.add(JniPlugin())
                flutter.plugins.add(JniFlutterPlugin())
                flutter.plugins.add(FlutterSecureStoragePlugin())
                val messenger = flutter.dartExecutor.binaryMessenger
                http = SubscriptionChannel(messenger)
                AppAppearance.register(app, messenger)
                channel = MethodChannel(messenger, CHANNEL).also {
                    it.setMethodCallHandler(::handle)
                }
                flutter.dartExecutor.executeDartEntrypoint(
                    DartExecutor.DartEntrypoint(bundle, "runSubscriptionWorker")
                )
            } catch (_: LinkageError) {
                finish(null)
            } catch (_: Exception) {
                finish(null)
            }
        }

        @Suppress("DEPRECATION")
        fun handle(call: MethodCall, result: MethodChannel.Result) {
            try {
                when (call.method) {
                    "start" -> {
                        if (!cold || !allowed()) return result.success(null)
                        val version = packageManager.getPackageInfo(packageName, 0).versionName
                        result.success(mapOf(
                            "app" to version.orEmpty(),
                            "id" to Settings.Secure.getString(contentResolver,
                                Settings.Secure.ANDROID_ID).orEmpty(),
                            "model" to Build.MANUFACTURER + " " + Build.MODEL,
                            "version" to Build.VERSION.RELEASE
                        ))
                    }
                    "allowed" -> {
                        val required = call.arguments as? Boolean ?: return result.success(false)
                        requireUnmetered = requireUnmetered || required
                        result.success(allowed())
                    }
                    "invalidate" -> {
                        if (!allowed()) return result.success(false)
                        val data = call.arguments as? List<*> ?: return result.success(false)
                        if (data.size > 50000) return result.success(false)
                        val ids = data.map { (it as Number).toLong() }.toSet()
                        VpnState.worker.execute {
                            val ok = runCatching {
                                check(idle())
                                val state = LastSession.prefs(app)
                                val primary = state.getLong("node", -1)
                                val others = state.getStringSet("selectorIds", emptySet()).orEmpty()
                                if (SubscriptionPlan.stale(ids, primary, others)) LastSession.clear(app)
                            }.isSuccess
                            VpnState.main.post { if (live === this) result.success(ok && allowed()) }
                        }
                    }
                    "finish" -> {
                        if (!cold) return result.notImplemented()
                        result.success(null)
                        VpnState.main.post { finish(SubscriptionPlan.read(call.arguments)) }
                    }
                    else -> result.notImplemented()
                }
            } catch (_: Exception) {
                result.error("unavailable", null, null)
            }
        }

        fun stop() {
            if (live !== this || stopped) return
            stopped = true
            if (cold && engine == null) return finish(null)
            VpnState.main.postDelayed(deadline, STOP_GRACE)
            runCatching { channel?.invokeMethod("stop", null) }
        }

        fun finish(proposed: SubscriptionPlan?) {
            if (live !== this) return
            live = null
            VpnState.main.removeCallbacks(timeout)
            VpnState.main.removeCallbacks(deadline)
            network?.let { runCatching { manager.unregisterNetworkCallback(it) } }
            if (cold) {
                channel?.setMethodCallHandler(null)
                runCatching { http?.detach() }
                runCatching { engine?.destroy() }
            }
            val next = replacement ?: if (!stopped) proposed else null
            val scheduled = next != null && schedule(app, next, params.jobId)
            if (!systemStopped) jobFinished(params, !scheduled)
            for (waiter in waiters) runCatching { waiter.success(null) }
            waiters.clear()
        }
    }
}
