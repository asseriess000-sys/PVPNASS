package online.pvpnass.client

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.os.PersistableBundle

// Единственный источник расписания — собственное задание JobScheduler.
// Оно появляется только после подтверждения в настройках геоданных.
class GeoJob : JobService() {
    companion object {
        private const val JOB = 17605
        private const val DAYS = "days"
        private const val SHORT = "geo.shortAgent"
        private const val ATTEMPT = "geo.lastAttempt"
        private const val RESULT = "geo.lastResult"

        @Volatile private var running: GeoUpdateChannel.Work? = null

        internal fun cancelActive() { running?.cancel() }

        // Ранний тестовый APK мог поместить подтверждённое расписание
        // геоданных в тот же слот, что и первое обновление подписок.
        // Переносим только собственное периодическое задание GeoJob.
        internal fun moveLegacy(c: Context, oldId: Int) {
            val jobs = c.getSystemService(JobScheduler::class.java)
            val old = jobs.getPendingJob(oldId) ?: return
            val service = ComponentName(c, GeoJob::class.java)
            if (old.service != service) return
            val days = old.extras.getInt(DAYS)
            if (old.isPeriodic && days > 0 && days in GeoPlan.choices && jobs.getPendingJob(JOB) == null) {
                schedule(c, days)
            }
            if (jobs.getPendingJob(oldId)?.service == service) jobs.cancel(oldId)
        }

        internal fun manual(c: Context) = GeoPlan(compact = LastSession.prefs(c).getBoolean(SHORT, false))

        internal fun setAgent(c: Context, compact: Boolean) {
            ensureGeo(LastSession.prefs(c).edit().putBoolean(SHORT, compact).commit(), "schedule")
        }

        private fun interval(c: Context): Int {
            val saved = c.getSystemService(JobScheduler::class.java).getPendingJob(JOB) ?: return 0
            val days = saved.extras.getInt(DAYS)
            ensureGeo(days in GeoPlan.choices && days > 0 && saved.isPeriodic &&
                saved.service == ComponentName(c, GeoJob::class.java), "schedule")
            return days
        }

        internal fun schedule(c: Context, days: Int) {
            ensureGeo(days in GeoPlan.choices, "invalid")
            try {
                val scheduler = c.getSystemService(JobScheduler::class.java)
                if (days == 0) {
                    scheduler.cancel(JOB)
                } else {
                    val info = JobInfo.Builder(JOB, ComponentName(c, GeoJob::class.java))
                        .setExtras(PersistableBundle().apply { putInt(DAYS, days) })
                        .setRequiredNetworkType(JobInfo.NETWORK_TYPE_UNMETERED)
                        .setPersisted(true)
                        .setPeriodic(GeoPlan(days).interval, 2 * 60 * 60 * 1000L)
                    if (Build.VERSION.SDK_INT >= 26) info.setRequiresBatteryNotLow(true)
                    ensureGeo(scheduler.schedule(info.build()) == JobScheduler.RESULT_SUCCESS, "schedule")
                }
                ensureGeo(interval(c) == days, "schedule")
            } catch (_: Exception) {
                throw GeoProblem("schedule")
            }
        }

        internal fun status(c: Context): Map<String, Any?> {
            val prefs = LastSession.prefs(c)
            return mapOf(
                "days" to runCatching { interval(c) }.getOrNull(),
                "compact" to manual(c).compact,
                "running" to (running?.cancelled == false),
                "result" to prefs.getString(RESULT, null),
                "attempt" to prefs.getLong(ATTEMPT, 0).takeIf { it > 0 },
            )
        }
    }

    private var current: GeoUpdateChannel.Work? = null

    private fun unmetered(): Boolean {
        val cm = getSystemService(ConnectivityManager::class.java)
        val caps = cm.getNetworkCapabilities(cm.activeNetwork) ?: return false
        return caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) &&
            caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) &&
            caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)
    }

    override fun onStartJob(params: JobParameters): Boolean {
        val days = params.extras.getInt(DAYS)
        if (params.jobId != JOB || days !in GeoPlan.choices || days == 0 || current != null) return false
        val work = GeoUpdateChannel.Work()
        val route = GeoUpdateChannel.Route.current()
        current = work
        running = work
        val timer = Runnable { work.cancel(expired = true) }
        VpnState.main.postDelayed(timer, 180_000)
        GeoUpdateChannel.worker.execute {
            val outcome = try {
                val plan = manual(this).copy(days = interval(this))
                val pending = LastSession.prefs(this).getBoolean("active", false)
                ensureGeo(plan.canRun(days, unmetered(), ReleaseHttp.route(), pending), "busy")
                ensureGeo(!work.cancelled, "cancel")
                work.withNetwork(route, plan) { reader ->
                    val pair = work.check(reader, route)
                    val state = GeoRuntime.status(this, pair)
                    ensureGeo(state["fallback"] == false, "invalid")
                    if (state["available"] == true) {
                        ensureGeo(unmetered(), "busy")
                        work.install(this, pair, reader, route)
                        "saved"
                    } else "current"
                }
            } catch (e: GeoProblem) {
                e.code
            } catch (_: Exception) {
                "network"
            }
            val status = when {
                work.timeout -> "network"
                work.cancelled -> "cancel"
                else -> outcome
            }
            // Сохраняем только локальный код и время. Без заголовков, ссылок
            // и содержимого ответа GitHub или работающего профиля.
            runCatching {
                LastSession.prefs(this).edit().putString(RESULT, status)
                    .putLong(ATTEMPT, System.currentTimeMillis()).apply()
            }
            VpnState.main.post {
                VpnState.main.removeCallbacks(timer)
                if (running === work) running = null
                if (current === work) {
                    current = null
                    jobFinished(params, false)
                }
            }
        }
        return true
    }

    override fun onStopJob(params: JobParameters): Boolean {
        // Android снял ограничения выполнения. Прекращаем передачу сразу,
        // следующая попытка останется в выбранном периоде без частых повторов.
        current?.cancel()
        current = null
        return false
    }

    override fun onDestroy() {
        current?.cancel()
        current = null
        super.onDestroy()
    }
}
