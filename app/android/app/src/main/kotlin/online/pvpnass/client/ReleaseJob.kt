package online.pvpnass.client

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PersistableBundle
import org.json.JSONArray
import java.io.ByteArrayOutputStream
import kotlin.concurrent.thread

// Системный планировщик может разбудить клиент без окна. Только метаданные
// публичных выпусков через уже действующий маршрут. Ни APK, ни автозапуска.
class ReleaseJob : JobService() {
    companion object {
        const val OPEN = "online.pvpnass.client.RELEASE"
        private const val JOB = 17602
        private const val CHANNEL = "releases"
        private const val REPO = "asseriess000-sys/PVPNASS"

        @Suppress("DEPRECATION")
        private fun build(context: Context) =
            context.packageManager.getPackageInfo(context.packageName, 0).versionCode

        fun configure(c: Context, args: Map<*, *>): Boolean {
            ReleaseInstaller.selectChannel(args["beta"] == true)
            val scheduler = c.getSystemService(JobScheduler::class.java)
            val manager = c.getSystemService(NotificationManager::class.java)
            val old = scheduler.getPendingJob(JOB)?.extras
            if (args["enabled"] != true) {
                scheduler.cancel(JOB)
                manager.cancel(JOB)
                return true
            }
            val e = PersistableBundle()
            val texts = listOf("current", "asset", "channel", "title")
            for (key in texts) {
                e.putString(key, args[key] as? String ?: return false)
            }
            e.putBoolean("beta", args["beta"] == true)
            e.putInt("build", build(c))
            e.putInt("intervalHours", 6)
            if (old == null || old.getBoolean("beta") != e.getBoolean("beta") ||
                old.getInt("build") != e.getInt("build") ||
                old.getInt("intervalHours") != e.getInt("intervalHours") ||
                texts.any { e.getString(it) != old.getString(it) }) {
                manager.cancel(JOB)
                val job = JobInfo.Builder(JOB, ComponentName(c, ReleaseJob::class.java))
                    .setPersisted(true)
                    .setPeriodic(6 * 60 * 60 * 1000L)
                    .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                    .setExtras(e)
                    .build()
                if (scheduler.schedule(job) != JobScheduler.RESULT_SUCCESS) return false
            }
            (args["available"] as? String)?.let { notifyVersion(c, e, it) }
            return true
        }

        @Suppress("DEPRECATION")
        private fun notifyVersion(c: Context, e: PersistableBundle, version: String) {
            val current = ReleaseVersion.parse(e.getString("current") ?: return) ?: return
            val next = ReleaseVersion.androidVersion(version) ?: return
            if (next <= current || (next.preview && !e.getBoolean("beta"))) return
            val prefs = c.getSharedPreferences(CHANNEL, MODE_PRIVATE)
            if (prefs.getString("seen", null) == version) return
            val manager = c.getSystemService(NotificationManager::class.java)
            if (!manager.areNotificationsEnabled()) return
            if (Build.VERSION.SDK_INT >= 26) {
                manager.createNotificationChannel(NotificationChannel(
                    CHANNEL, e.getString("channel"), NotificationManager.IMPORTANCE_DEFAULT))
                if (manager.getNotificationChannel(CHANNEL)?.importance == 0) return
            }
            val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, CHANNEL)
                else Notification.Builder(c)
            val intent = Intent(c, MainActivity::class.java).setAction(OPEN)
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            val open = PendingIntent.getActivity(c, JOB, intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            manager.notify(JOB, builder.setSmallIcon(R.drawable.ic_vpn)
                .setContentTitle(e.getString("title")).setContentText("PVPNASS $version")
                .setAutoCancel(true).setContentIntent(open).build())
            prefs.edit().putString("seen", version).apply()
        }
    }

    private val main = Handler(Looper.getMainLooper())
    private var running: JobParameters? = null
    private var request: ReleaseHttp.Transfer? = null

    override fun onStartJob(params: JobParameters): Boolean {
        val e = params.extras
        if (e.getInt("build") != build(this)) return false
        val retry = getSharedPreferences(CHANNEL, MODE_PRIVATE).getLong("retryAt", 0)
        if (retry > System.currentTimeMillis()) return false
        request?.let(ReleaseHttp::cancelAsync)
        running = params
        val transfer = ReleaseHttp.Transfer()
        request = transfer
        thread(name = "PVPNASS releases") {
            val result = runCatching { transfer.use { latest(e, it) } }.getOrNull()
            main.post {
                if (running !== params) return@post
                running = null
                request = null
                val active = getSystemService(JobScheduler::class.java).getPendingJob(JOB)?.extras
                if (result != null && active != null && active.getBoolean("beta") == e.getBoolean("beta")
                    && active.getString("current") == e.getString("current")) {
                    runCatching { notifyVersion(this, e, result) }
                }
                jobFinished(params, false)
            }
        }
        return true
    }

    override fun onStopJob(params: JobParameters): Boolean {
        if (running === params) {
            running = null
            request?.let(ReleaseHttp::cancelAsync)
            request = null
        }
        return false
    }

    @Suppress("UNCHECKED_CAST")
    private fun latest(e: PersistableBundle, transfer: ReleaseHttp.Transfer): String? {
        val current = ReleaseVersion.parse(e.getString("current") ?: return null) ?: return null
        var best = current
        val platform = e.getString("asset") ?: return null
        val sha = Regex("sha256:[a-fA-F0-9]{64}")
        var total = 0
        for (page in 1..8) {
            val reply = transfer.open(page, InstallPolicy.endpoint(page), "PVPNASS/${current.name} (android)")
            val headers = reply["headers"] as Map<String, String>
            val status = reply["status"] as Int
            if (status == 429 || status == 403 && (headers["x-ratelimit-remaining"] == "0" ||
                    headers["retry-after"] != null)) {
                val now = System.currentTimeMillis()
                val seconds = headers["retry-after"]?.toLongOrNull() ?:
                    headers["x-ratelimit-reset"]?.toLongOrNull()?.let { it - now / 1000 } ?: 60L
                getSharedPreferences(CHANNEL, MODE_PRIVATE).edit()
                    .putLong("retryAt", now + seconds.coerceIn(1, 86400) * 1000).apply()
                return null
            }
            if (status != 200) return null
            val bytes = ByteArrayOutputStream()
            while (true) {
                val data = transfer.read(page)
                if (data.isEmpty()) break
                total += data.size
                if (total > 16 * 1024 * 1024 || bytes.size() + data.size > 4 * 1024 * 1024) return null
                bytes.write(data)
            }
            if (headers["content-length"]?.let { it.toIntOrNull() != bytes.size() } == true) return null
            val list = JSONArray(bytes.toString("UTF-8"))
            if (list.length() > 100) return null
            for (i in 0 until list.length()) {
                val item = list.optJSONObject(i) ?: continue
                val tag = item.optString("tag_name")
                val v = ReleaseVersion.androidTag(tag) ?: continue
                if (v <= best || item.opt("draft") != false ||
                    item.opt("prerelease") != v.preview || item.isNull("published_at") ||
                    v.preview && !e.getBoolean("beta")) continue
                val assets = item.optJSONArray("assets") ?: continue
                for (j in 0 until assets.length()) {
                    val a = assets.optJSONObject(j) ?: continue
                    val name = a.optString("name")
                    if (name != "PVPNASS-${v.name}-$platform" &&
                        name != "PVPNASS-${v.name}-android-universal.apk") continue
                    if (a.optString("state") != "uploaded" ||
                        a.optLong("size", -1) !in 1L..134217728L) continue
                    if (a.optString("browser_download_url") ==
                        "https://github.com/$REPO/releases/download/$tag/$name" &&
                        sha.matches(a.optString("digest"))) best = v
                }
            }
            if (!headers["link"].orEmpty().contains("rel=\"next\"", ignoreCase = true)) {
                return best.name.takeUnless { best <= current }
            }
        }
        // Неполная лента не является основанием предлагать устаревший пакет.
        return null
    }
}
