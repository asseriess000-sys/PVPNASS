package online.pvpnass.client

import android.Manifest
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.VpnService
import android.os.Build
import android.provider.Settings
import bridge.Bridge
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private var waiting: JSONObject? = null
    private var events: EventChannel.EventSink? = null
    override fun getDartEntrypointArgs(): List<String>? =
        if (intent.getBooleanExtra("manual", false)) listOf("--no-autoconnect") else null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        // Проверка загрузки JNI без запуска ядра, разрешений или сетевых запросов.
        if (intent.getBooleanExtra("manual", false)) {
            VpnState.worker.execute {
                val version = runCatching { Bridge.version() }.getOrDefault("unavailable")
                android.util.Log.i("PVPNASS-Preview", "Xray $version")
            }
        }
        val messenger = engine.dartExecutor.binaryMessenger
        EventChannel(messenger, "pvpnass/events").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(args: Any?, sink: EventChannel.EventSink) {
                events = sink
                VpnState.sink = sink
                sink.success(VpnState.snapshot)
            }
            override fun onCancel(args: Any?) { detach() }
        })
        MethodChannel(messenger, "pvpnass/vpn").setMethodCallHandler { call, result ->
            when (call.method) {
                "device" -> result.success(mapOf("id" to Settings.Secure.getString(contentResolver,
                    Settings.Secure.ANDROID_ID), "model" to (Build.MANUFACTURER + " " + Build.MODEL),
                    "version" to Build.VERSION.RELEASE))
                "state" -> result.success(VpnState.snapshot)
                "connect" -> {
                    if (!VpnState.active && waiting == null) {
                        waiting = JSONObject(call.arguments as Map<*, *>)
                        VpnState.emit("connecting", waiting)
                        requestAccess()
                    }
                    result.success(null)
                }
                "stop" -> {
                    if (waiting != null || !VpnState.active) {
                        waiting = null
                        VpnState.emit("disconnected")
                    } else VpnState.launch(this, "stop")
                    result.success(null)
                }
                "clearProfile" -> {
                    VpnState.worker.execute {
                        LastSession.clear(this)
                        VpnState.main.post { result.success(null) }
                    }
                }
                "boot" -> {
                    LastSession.prefs(this).edit().putBoolean("boot", call.arguments == true).apply()
                    result.success(null)
                }
                "retain" -> {
                    val ids = (call.arguments as List<*>).map { (it as Number).toLong() }
                    VpnState.worker.execute {
                        val id = LastSession.prefs(this).getLong("node", -1)
                        if (id >= 0 && id !in ids) LastSession.clear(this)
                    }
                    result.success(null)
                }
                "apps" -> VpnState.probes.execute {
                    val apps = runCatching { installedApps() }.getOrNull()
                    VpnState.main.post { result.success(apps) }
                }
                "cancel" -> {
                    Bridge.cancelProbes()
                    result.success(null)
                }
                "measure" -> VpnState.probes.execute {
                    val ms = runCatching {
                        VpnState.assets(applicationContext)
                        Bridge.measureDelay(call.argument<String>("config")!!,
                            call.argument<String>("tag")!!, call.argument<Boolean>("fresh")!!,
                            call.argument<Int>("samples")!!.toLong(), call.argument<Int>("timeout")!!.toLong())
                    }.getOrDefault(-1L)
                    VpnState.main.post { result.success(ms) }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun detach() {
        if (VpnState.sink === events) VpnState.sink = null
        events = null
    }
    override fun cleanUpFlutterEngine(engine: FlutterEngine) {
        detach()
        if (waiting != null) deny()
        super.cleanUpFlutterEngine(engine)
    }
    private fun deny() {
        VpnState.emit("error", waiting, "permissionDenied")
        waiting = null
    }
    @Suppress("DEPRECATION")
    private fun requestAccess() {
        try {
            val permission = VpnService.prepare(this)
            if (permission != null) startActivityForResult(permission, 401)
            else if (Build.VERSION.SDK_INT >= 33 &&
                checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED &&
                !LastSession.prefs(this).getBoolean("asked", false)) {
                LastSession.prefs(this).edit().putBoolean("asked", true).apply()
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 402)
            } else startVpn()
        } catch (_: Exception) { deny() }
    }

    private fun startVpn() {
        val r = waiting ?: return
        try {
            VpnState.pending = r
            VpnState.launch(this, "connect")
            waiting = null
        } catch (_: Exception) {
            VpnState.pending = null
            deny()
        }
    }
    override fun onActivityResult(code: Int, result: Int, data: Intent?) {
        if (code != 401) super.onActivityResult(code, result, data)
        else if (waiting != null) {
            if (result == RESULT_OK) requestAccess() else deny()
        }
    }
    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, results: IntArray) {
        if (code == 402) startVpn() else super.onRequestPermissionsResult(code, permissions, results)
    }

    @Suppress("DEPRECATION")
    private fun installedApps(): List<Map<String, Any>> {
        val pm = packageManager
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        return pm.queryIntentActivities(launcher, 0).map { it.activityInfo.applicationInfo }
            .distinctBy { it.packageName }.filter { it.packageName != packageName }
            .map { app ->
                val bitmap = Bitmap.createBitmap(72, 72, Bitmap.Config.ARGB_8888)
                app.loadIcon(pm).apply {
                    setBounds(0, 0, 72, 72)
                    draw(Canvas(bitmap))
                }
                val bytes = ByteArrayOutputStream()
                bitmap.compress(Bitmap.CompressFormat.PNG, 100, bytes)
                mapOf("id" to app.packageName, "name" to app.loadLabel(pm).toString(),
                    "system" to ((app.flags and ApplicationInfo.FLAG_SYSTEM) != 0),
                    "icon" to bytes.toByteArray())
            }.sortedBy { it["name"].toString().lowercase() }
    }
}
