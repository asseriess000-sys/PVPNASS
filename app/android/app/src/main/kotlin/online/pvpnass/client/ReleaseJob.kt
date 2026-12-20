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
import java.net.URL
import javax.net.ssl.HttpsURLConnection
import kotlin.concurrent.thread

// Системный планировщик может разбудить клиент без окна. Только метаданные
// публичных выпусков. VPN, базу подписок и файлы обновления здесь не открываем.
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
            val scheduler = c.getSystemService(JobScheduler::class.java)
            val manager = c.getSystemService(NotificationManager::class.java)
            val old = scheduler.getPendingJob(JOB)?.extras
            if (args["enabled"] != true) {
                scheduler.cancel(JOB)
                manager.cancel(JOB)
                return true
            }
            val e = PersistableBundle()
            for (key in listOf("current", "asset", "channel", "title")) {
                e.putString(key, args[key] as? String ?: return false)
            }
            e.putBoolean("beta", args["beta"] == true)
            e.putInt("build", build(c))
            e.putInt("intervalHours", 6)
            if (old == null || e.keySet().any { e[it] != old[it] }) {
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
            val next = ReleaseVersion.parse(version) ?: return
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

    override fun onStartJob(params: JobParameters): Boolean {
        val e = params.extras
        if (e.getInt("build") != build(this)) return false
        running = params
        thread(name = "PVPNASS releases") {
            val result = runCatching { latest(e) }.getOrNull()
            main.post {
                if (running !== params) return@post
                running = null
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
        if (running === params) running = null
        return false
    }

    private fun latest(e: PersistableBundle): String? {
        var best = ReleaseVersion.parse(e.getString("current") ?: return null) ?: return null
        val platform = e.getString("asset") ?: return null
        val conn = URL("https://api.github.com/repos/$REPO/releases?per_page=50")
            .openConnection() as HttpsURLConnection
        val bytes = ByteArrayOutputStream()
        try {
            conn.connectTimeout = 6000
            conn.readTimeout = 8000
            conn.instanceFollowRedirects = false
            conn.setRequestProperty("User-Agent", "PVPNASS/${best.name} (android)")
            if (conn.responseCode != 200) return null
            conn.inputStream.use { input ->
                val buffer = ByteArray(16384)
                while (true) {
                    val count = input.read(buffer)
                    if (count < 0) break
                    if (bytes.size() + count > 4 * 1024 * 1024) return null
                    bytes.write(buffer, 0, count)
                }
            }
        } finally { conn.disconnect() }
        val list = JSONArray(bytes.toString("UTF-8"))
        val sha = Regex("sha256:[a-fA-F0-9]{64}")
        for (i in 0 until list.length()) {
            val item = list.optJSONObject(i) ?: continue
            val tag = item.optString("tag_name")
            val v = ReleaseVersion.parse(tag) ?: continue
            if (v <= best || item.optBoolean("draft", true)) continue
            if (!e.getBoolean("beta") && (v.preview || item.optBoolean("prerelease"))) continue
            val assets = item.optJSONArray("assets") ?: continue
            for (j in 0 until assets.length()) {
                val a = assets.optJSONObject(j) ?: continue
                val name = a.optString("name")
                if (name != "PVPNASS-${v.name}-$platform" &&
                    name != "PVPNASS-${v.name}-android-universal.apk") continue
                if (a.optString("browser_download_url") == "https://github.com/$REPO/releases/download/$tag/$name"
                    && sha.matches(a.optString("digest"))) best = v
            }
        }
        return best.name.takeUnless { it == e.getString("current") }
    }
}
