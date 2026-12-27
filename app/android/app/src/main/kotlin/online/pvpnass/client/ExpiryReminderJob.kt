package online.pvpnass.client

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.os.Build
import java.util.Locale

/** Отдельное задание без сети, движка Flutter, ключей подписки и VPN.
 * JobScheduler видит только минимальную задержку. */
class ExpiryReminderJob : JobService() {
    companion object {
        private const val FIRST = 17606
        private const val SECOND = 17607
        private const val NOTICE = 614
        private const val CHANNEL = "subscription-expiry"

        private fun store(c: Context) = c.getSharedPreferences(CHANNEL, Context.MODE_PRIVATE)

        private fun dates(c: Context, key: String) = store(c)
            .getStringSet(key, emptySet()).orEmpty().mapNotNull { it.toLongOrNull() }.toSet()

        @Synchronized
        internal fun update(c: Context, raw: Any?): Boolean = runCatching {
            val now = System.currentTimeMillis()
            val plan = ExpiryPolicy.read(raw, dates(c, "notified"), now) ?: return false
            val old = dates(c, "dates")
            if (plan.dates.isEmpty() && old.isEmpty() && !store(c).contains("due")) return true
            if (old != plan.dates) {
                c.getSystemService(NotificationManager::class.java).cancel(NOTICE)
            }
            persist(c, plan, now, null)
        }.getOrDefault(false)

        private fun persist(c: Context, plan: ExpiryPolicy, now: Long, running: Int?): Boolean {
            val jobs = c.getSystemService(JobScheduler::class.java)
            val state = store(c)
            val next = plan.next(now, includeDue = running == null)
            val same = running == null && next != null &&
                state.getLong("due", 0L) == next &&
                (jobs.getPendingJob(FIRST) != null || jobs.getPendingJob(SECOND) != null)
            if (same && plan.dates == dates(c, "dates") &&
                plan.notified == dates(c, "notified") &&
                plan.language == state.getString("language", null)) return true
            if (plan.dates.isEmpty()) {
                state.edit().clear().apply()
                c.getSystemService(NotificationManager::class.java).cancel(NOTICE)
            } else {
                state.edit().putString("language", plan.language)
                    .putStringSet("dates", plan.dates.map { it.toString() }.toSet())
                    .putStringSet("notified", plan.notified.map { it.toString() }.toSet())
                    .putLong("due", next ?: 0L).apply()
            }
            if (same) return true
            val id = if (running == FIRST) SECOND else FIRST
            // Не заменяем выполняющееся задание его собственным идентификатором.
            if (next != null) {
                val job = JobInfo.Builder(id, ComponentName(c, ExpiryReminderJob::class.java))
                    .setPersisted(true)
                    .setMinimumLatency(maxOf(5_000L, next - now))
                    .build()
                if (jobs.schedule(job) != JobScheduler.RESULT_SUCCESS) {
                    state.edit().remove("due").apply()
                    return false
                }
            }
            for (slot in listOf(FIRST, SECOND)) {
                if (slot != running && (next == null || slot != id)) jobs.cancel(slot)
            }
            return true
        }

        @Suppress("DEPRECATION")
        private fun deliver(c: Context, language: String, remaining: Long): Boolean {
            if (Build.VERSION.SDK_INT >= 33 &&
                c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                return false
            }
            val manager = c.getSystemService(NotificationManager::class.java)
            if (!manager.areNotificationsEnabled()) return false
            val resources = c.createConfigurationContext(Configuration(c.resources.configuration).apply {
                setLocale(Locale.forLanguageTag(language))
            })
            val title = resources.getString(R.string.subscription_expiry_title)
            val message = resources.getString(R.string.subscription_expiry_reminder)
            val builder = if (Build.VERSION.SDK_INT >= 26) {
                manager.createNotificationChannel(NotificationChannel(
                    CHANNEL, title, NotificationManager.IMPORTANCE_DEFAULT))
                if (manager.getNotificationChannel(CHANNEL)?.importance == NotificationManager.IMPORTANCE_NONE) {
                    return false
                }
                Notification.Builder(c, CHANNEL).setTimeoutAfter(minOf(remaining, 24L * 3_600_000L))
            } else Notification.Builder(c)
            val notice = builder.setSmallIcon(R.drawable.ic_vpn).setContentTitle(title)
                .setContentText(message).setStyle(Notification.BigTextStyle().bigText(message))
                .setContentIntent(VpnWidget.shortcut(c, servers = false))
                .setVisibility(Notification.VISIBILITY_SECRET)
                .setAutoCancel(true).setOnlyAlertOnce(true).build()
            manager.notify(NOTICE, notice)
            return true
        }

        @Synchronized
        private fun run(c: Context, id: Int) {
            val state = store(c)
            val now = System.currentTimeMillis()
            val plan = ExpiryPolicy.read(
                mapOf("dates" to dates(c, "dates").toList(), "language" to state.getString("language", "en")),
                dates(c, "notified"), now,
            ) ?: return
            val expires = plan.due(now).minOrNull()
            val result = if (expires != null &&
                runCatching { deliver(c, plan.language, expires - now) }.getOrDefault(false)) {
                plan.delivered(now)
            } else plan
            persist(c, result, now, id)
        }
    }

    override fun onStartJob(params: JobParameters): Boolean {
        runCatching { run(this, params.jobId) }
        return false
    }

    override fun onStopJob(params: JobParameters): Boolean = false
}
