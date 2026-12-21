package online.pvpnass.client

import android.Manifest
import android.app.StatusBarManager
import android.content.ComponentName
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.Icon
import android.net.ConnectivityManager
import android.net.Network
import android.net.VpnService
import android.os.Build
import android.provider.Settings
import android.service.quicksettings.TileService
import bridge.Bridge
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private var waiting: JSONObject? = null
    private val permissionRequest = PermissionRequest()
    private val windowToken = Any()
    private val activeCheck = ActiveTunnelCheck()
    private var events: EventChannel.EventSink? = null
    private var navigation: MethodChannel? = null
    private var privateDisplay: PrivateDisplayChannel? = null
    private var destination: String? = null
    private var probeClient: ProbeClient? = null
    private var subscriptionChannel: SubscriptionChannel? = null
    private var stickerShare: StickerShareChannel? = null
    private var documents: LocalDocumentChannel? = null
    private var initialShare: Intent? = null
    private var networkType: NetworkTypeChannel? = null
    private var geoData: GeoDataChannel? = null
    private var jobs: MethodChannel? = null
    private var paths: ConnectivityManager.NetworkCallback? = null

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        if (intent.action == Intent.ACTION_SEND) {
            // Не передаём произвольные URI, текст и extras плагинам Flutter,
            // включая обработчик deep link и параметры запуска приложения.
            if (savedInstanceState == null) initialShare = intent
            intent = Intent(Intent.ACTION_SEND).setComponent(componentName)
        } else Automation.discardMisroutedCommand(intent)
        super.onCreate(savedInstanceState)
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) Automation.clearExpiredClip(applicationContext)
    }

    // Замеры работают и при выключенном VPN. Смена транспорта инвалидирует
    // общую очередь, уже сохранённые результаты и ещё не начатые задания.
    private fun watchPaths() {
        val cm = getSystemService(ConnectivityManager::class.java)
        var current = cm.activeNetwork
        val listener = object : ConnectivityManager.NetworkCallback() {
            private fun changed(next: Network?, lost: Network? = null) {
                VpnState.main.post {
                    if (paths !== this || current == next ||
                        (lost != null && lost != current)) return@post
                    current = next
                    events?.success(mapOf("pathChanged" to true))
                    activeCheck.cancel()
                    cancelProbes()
                }
            }
            override fun onAvailable(n: Network) = changed(n)
            override fun onLost(n: Network) = changed(null, n)
        }
        paths = listener
        runCatching { cm.registerDefaultNetworkCallback(listener) }
    }

    private fun cancelProbes() {
        probeClient?.cancel()
    }
    override fun onStart() {
        super.onStart()
        VpnState.windows.start(windowToken)
        activeCheck.onVisible(true)
        networkType?.onVisible(true)
        events?.success(VpnState.snapshot)
        VpnState.refreshStats?.invoke()
    }

    override fun onStop() {
        VpnState.windows.stop(windowToken)
        activeCheck.onVisible(false)
        stickerShare?.clear()
        documents?.onStop()
        networkType?.onVisible(false)
        super.onStop()
    }

    private fun capture(action: String?) {
        destination = when (action) {
            VpnWidget.SERVERS -> "servers"
            ReleaseJob.OPEN -> "updates"
            VpnWidget.HOME, TileService.ACTION_QS_TILE_PREFERENCES -> "home"
            else -> return
        }
    }

    override fun onNewIntent(intent: Intent) {
        if (intent.action == Intent.ACTION_SEND) {
            super.onNewIntent(Intent(Intent.ACTION_SEND).setComponent(componentName))
            stickerShare?.receive(intent)
            return
        }
        stickerShare?.clear()
        Automation.discardMisroutedCommand(intent)
        super.onNewIntent(intent)
        capture(intent.action)
        if (destination != null) navigation?.invokeMethod("ready", null)
    }

    override fun getDartEntrypointArgs(): List<String>? = when {
        intent.getBooleanExtra("manual", false) -> listOf("--no-autoconnect")
        intent.action == Intent.ACTION_VIEW || intent.action == Intent.ACTION_SEND -> listOf("--from-tile")
        // Удержание открывает окно, даже при холодном старте с автоподключением.
        intent.action == TileService.ACTION_QS_TILE_PREFERENCES ||
            intent.action == VpnWidget.SERVERS || intent.action == VpnWidget.HOME ||
            intent.action == ReleaseJob.OPEN -> listOf("--from-tile")
        else -> null
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        AppAppearance.register(this, engine.dartExecutor.binaryMessenger)
        subscriptionChannel = SubscriptionChannel(engine.dartExecutor.binaryMessenger)
        stickerShare = StickerShareChannel(this, engine.dartExecutor.binaryMessenger)
        documents = LocalDocumentChannel(this, engine.dartExecutor.binaryMessenger)
        initialShare?.let { stickerShare?.receive(it) }
        initialShare = null
        networkType = NetworkTypeChannel(this, engine.dartExecutor.binaryMessenger)
        geoData = GeoDataChannel(this, engine.dartExecutor.binaryMessenger)
        jobs = SubscriptionJob.attach(applicationContext, engine.dartExecutor.binaryMessenger,
            intent.getBooleanExtra("manual", false))
        // Проверка загрузки JNI без запуска ядра, разрешений или сетевых запросов.
        if (intent.getBooleanExtra("manual", false)) {
            VpnState.worker.execute {
                val version = runCatching { Bridge.version() }.getOrDefault("unavailable")
                android.util.Log.i("PVPNASS-Preview", "Xray $version")
            }
        }
        val messenger = engine.dartExecutor.binaryMessenger
        privateDisplay = PrivateDisplayChannel(window, messenger)
        capture(intent.action)
        navigation = MethodChannel(messenger, "pvpnass/shortcuts").also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method == "take") {
                    result.success(destination)
                    destination = null
                } else result.notImplemented()
            }
        }
        EventChannel(messenger, "pvpnass/events").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(args: Any?, sink: EventChannel.EventSink) {
                events = sink
                VpnState.windows.attach(windowToken, sink)
                sink.success(VpnState.snapshot)
                if (paths == null) watchPaths()
            }
            override fun onCancel(args: Any?) { detach() }
        })
        MethodChannel(messenger, "pvpnass/vpn").setMethodCallHandler { call, result ->
            when (call.method) {
                "installUpdate" -> ReleaseInstaller.begin(this, call.argument<String>("path"),
                    call.argument<Boolean>("system") == true, result)
                "updates" -> result.success(runCatching {
                    ReleaseJob.configure(applicationContext, call.arguments as Map<*, *>)
                }.getOrDefault(false))
                "device" -> result.success(buildMap<String, String> {
                    put("id", Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID).orEmpty())
                    put("model", Build.MANUFACTURER + " " + Build.MODEL)
                    put("version", Build.VERSION.RELEASE)
                    put("sdk", Build.VERSION.SDK_INT.toString())
                    if (Build.VERSION.SDK_INT >= 31) runCatching {
                        put("accent", (getColor(android.R.color.system_accent1_500).toLong() and 0xffffffffL).toString())
                    }
                })
                "automationState", "automationEnable", "automationRotate", "automationRevoke",
                "automationCopy" -> Automation.handle(this, call, result)
                "pinWidget" -> result.success(VpnWidget.requestPin(this))
                "requestTile" -> {
                    if (Build.VERSION.SDK_INT < 33) result.success("manual")
                    else try {
                        getSystemService(StatusBarManager::class.java).requestAddTileService(
                            ComponentName(this, VpnTile::class.java), "PVPNASS",
                            Icon.createWithResource(this, R.drawable.ic_vpn), mainExecutor
                        ) { status ->
                            result.success(when (status) {
                                StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ADDED -> "added"
                                StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ALREADY_ADDED -> "exists"
                                StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_NOT_ADDED -> "declined"
                                else -> "manual"
                            })
                        }
                    } catch (_: RuntimeException) {
                        result.success("manual")
                    }
                }
                "autoMtu" -> VpnState.worker.execute {
                    val mtu = AndroidPolicy.autoMtu(applicationContext)
                    VpnState.main.post { result.success(mtu) }
                }
                "checkActive" -> activeCheck.start(call.arguments, result)
                "cancelActiveCheck" -> {
                    activeCheck.cancel()
                    result.success(null)
                }
                "coreStats" -> VpnState.worker.execute {
                    val data = runCatching {
                        val state = VpnState.snapshot
                        val node = (call.arguments as? Number)?.toLong()
                        if (!VpnState.visible || state["phase"] != "connected" ||
                            node != null && state["node"] != node) return@runCatching null
                        val stats = JSONObject(Bridge.coreStats())
                        listOf("memoryMiB", "tcp", "udp").associateWith { stats.getInt(it) }
                    }.getOrNull()
                    VpnState.main.post { result.success(data) }
                }
                "activeOutbounds" -> {
                    val node = (call.arguments as? Number)?.toLong()
                    fun matches(): Boolean {
                        val state = VpnState.snapshot
                        return node != null && VpnState.visible &&
                            state["phase"] == "connected" && state["node"] == node
                    }
                    if (!matches()) result.success(null)
                    else VpnState.worker.execute {
                        val data = runCatching {
                            if (matches()) Bridge.activeOutbounds().ifEmpty { null } else null
                        }.getOrNull()
                        VpnState.main.post { result.success(data?.takeIf { matches() }) }
                    }
                }
                "checkRoutes" -> {
                    val routes = call.argument<List<String>>("routes").orEmpty()
                    val lan = call.argument<Boolean>("lan") == true
                    VpnState.worker.execute {
                        val ok = runCatching {
                            RoutePlan.build(routes, lan, Build.VERSION.SDK_INT, false)
                        }.isSuccess
                        VpnState.main.post { result.success(ok) }
                    }
                }
                "state" -> result.success(VpnState.snapshot)
                // Эти данные нужны только открытому экрану доступа. Не шлём
                // их каждую секунду в общий поток событий или в журнал.
                "proxyAccess" -> result.success(
                    if (VpnState.snapshot["phase"] == "connected") VpnState.proxyAccess else null)
                "proxyShare", "proxyShareInfo" -> ProxyShare.handle(this, call, result)
                "vpnProtection" -> VpnState.worker.execute {
                    // При недоступной службе или отказе ОС статус неизвестен.
                    val status = runCatching { VpnState.protectionStatus?.invoke() }.getOrNull()
                    VpnState.main.post { result.success(status) }
                }
                "batterySettings" -> result.success(runCatching {
                    startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                }.isSuccess)
                "vpnSettings" -> result.success(runCatching {
                    startActivity(Intent(Settings.ACTION_VPN_SETTINGS))
                }.isSuccess)
                "notification" -> {
                    val key = call.argument<String>("key")
                    if (key != null && key in setOf("android.showServer", "android.showSpeed",
                            "android.showSpeedIcon", "android.tileDetails",
                            "android.showDelay", "android.showSwitch", "android.widgetServers")) {
                        LastSession.prefs(this).edit().putBoolean(key, call.argument<Boolean>("enabled") == true).apply()
                        if (key == "android.widgetServers") runCatching { VpnWidget.refresh(applicationContext) }
                        if (key == "android.tileDetails") VpnState.tile?.update()
                        if (key.startsWith("android.show")) VpnState.refreshStats?.invoke()
                        result.success(null)
                    } else result.notImplemented()
                }
                "validate" -> {
                    val args = call.arguments as Map<*, *>
                    val context = applicationContext
                    VpnState.worker.execute {
                        val error = AndroidPolicy.validate(context, JSONObject(args))
                        VpnState.main.post { result.success(error) }
                    }
                }
                "connect" -> {
                    val epoch = call.argument<Number>("stopEpoch")?.toLong()
                    if (!VpnState.active && waiting == null && VpnState.stops.accepts(epoch)) {
                        waiting = JSONObject(call.arguments as Map<*, *>).also {
                            it.put("stopEpoch", VpnState.stops.current)
                        }
                        VpnState.emit("connecting", waiting)
                        requestAccess()
                    } else events?.success(VpnState.snapshot + ("stopEpoch" to VpnState.stops.current))
                    result.success(null)
                }
                "stop" -> {
                    activeCheck.cancel()
                    val managed = call.argument<Boolean>("managed") == true
                    if (waiting != null || !VpnState.active) {
                        VpnState.stops.stop(managed)
                        permissionRequest.cancel()
                        waiting = null
                        VpnState.emit("disconnected")
                    } else VpnState.launch(this, "stop", managed)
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
                        val exits = LastSession.prefs(this).getStringSet("selectorIds", emptySet()).orEmpty()
                        if ((id >= 0 && id !in ids) || exits.any { it.toLongOrNull() !in ids }) LastSession.clear(this)
                    }
                    result.success(null)
                }
                "apps" -> VpnState.probes.execute {
                    val apps = runCatching { installedApps() }.getOrNull()
                    VpnState.main.post { result.success(apps) }
                }
                "cancel" -> {
                    cancelProbes()
                    result.success(null)
                }
                "measure" -> {
                    val client = probeClient ?: ProbeClient(applicationContext).also { probeClient = it }
                    client.measure(call.arguments as Map<*, *>) { result.success(it) }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun detach() {
        paths?.let { listener ->
            runCatching { getSystemService(ConnectivityManager::class.java).unregisterNetworkCallback(listener) }
        }
        paths = null
        VpnState.windows.detach(windowToken)
        events = null
    }
    override fun cleanUpFlutterEngine(engine: FlutterEngine) {
        activeCheck.onVisible(false)
        VpnState.windows.stop(windowToken)
        subscriptionChannel?.detach()
        subscriptionChannel = null
        stickerShare?.detach()
        stickerShare = null
        documents?.detach()
        documents = null
        networkType?.detach()
        networkType = null
        geoData?.detach()
        geoData = null
        SubscriptionJob.detach(jobs)
        jobs = null
        ReleaseInstaller.detach(this)
        // Очередь пинга принадлежит окну. Не держим старые ядра замеров
        // после удаления задачи из недавних. Сам TUN принадлежит службе.
        cancelProbes()
        probeClient = null
        navigation?.setMethodCallHandler(null)
        navigation = null
        privateDisplay?.detach()
        privateDisplay = null
        detach()
        if (waiting != null) deny()
        super.cleanUpFlutterEngine(engine)
    }
    private fun deny() {
        permissionRequest.cancel()
        VpnState.emit("error", waiting, "permissionDenied")
        waiting = null
    }
    @Suppress("DEPRECATION")
    private fun requestAccess(vpnAlreadyAsked: Boolean = false) {
        val request = waiting ?: return
        if (!VpnState.stops.accepts(request.optLong("stopEpoch"))) {
            permissionRequest.cancel()
            waiting = null
            events?.success(VpnState.snapshot + ("stopEpoch" to VpnState.stops.current))
            return
        }
        try {
            val permission = if (request.optString("mode") == "proxy") null else VpnService.prepare(this)
            if (permission != null && vpnAlreadyAsked) deny()
            else if (permission != null) startActivityForResult(
                permission, permissionRequest.begin(PermissionRequest.Step.VPN))
            else if (Build.VERSION.SDK_INT >= 33 &&
                checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED &&
                !LastSession.prefs(this).getBoolean("asked", false)) {
                LastSession.prefs(this).edit().putBoolean("asked", true).apply()
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                    permissionRequest.begin(PermissionRequest.Step.NOTIFICATIONS))
            } else startSession()
        } catch (_: Exception) { deny() }
    }

    private fun startSession() {
        val r = waiting ?: return
        val epoch = r.optLong("stopEpoch")
        r.remove("stopEpoch")
        if (!VpnState.stops.accepts(epoch)) {
            waiting = null
            events?.success(VpnState.snapshot + ("stopEpoch" to VpnState.stops.current))
            return
        }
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
        if (documents?.result(code, result, data) == true) return
        if (code == ReleaseInstaller.ACCESS) ReleaseInstaller.resume(this)
        else if (code == ReleaseInstaller.CONFIRM) ReleaseInstaller.confirmed(this, result)
        else if (!permissionRequest.finish(PermissionRequest.Step.VPN, code))
            super.onActivityResult(code, result, data)
        else if (waiting != null) {
            if (result == RESULT_OK) requestAccess(vpnAlreadyAsked = true) else deny()
        }
    }
    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, results: IntArray) {
        if (permissionRequest.finish(PermissionRequest.Step.NOTIFICATIONS, code)) {
            // Разрешение на уведомления не является разрешением на VPN.
            // После диалога право на создание туннеля могло быть отозвано.
            requestAccess(vpnAlreadyAsked = true)
        } else super.onRequestPermissionsResult(code, permissions, results)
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
