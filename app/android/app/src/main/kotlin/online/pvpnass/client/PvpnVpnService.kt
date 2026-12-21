package online.pvpnass.client

import android.app.*
import android.content.*
import android.net.*
import android.os.*
import bridge.Bridge
import bridge.Profile
import org.json.JSONObject
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit

class PvpnVpnService : VpnService() {
    // Все операции с ядром идут последовательно, даже если окно уже закрыто.
    private val worker = VpnState.worker
    private var tun: ParcelFileDescriptor? = null
    private var request: JSONObject? = null
    private var tick: ScheduledFuture<*>? = null
    private var retry: ScheduledFuture<*>? = null
    private var startTime = 0L
    private var lastTime = 0L
    private var lastUp = 0L
    private var lastDown = 0L
    private var watcher: ConnectivityManager.NetworkCallback? = null
    private var prepared: Profile? = null
    private var coreRunning = false
    private val pathChecks = PathChecks()
    private var bindingFailed = false
    private var saved = false
    private var lastRouteStatus = ""
    private var recovery = RecoveryBudget()
    private var sessionEpoch = 0L
    private var lastNotification: List<Any?>? = null
    @Volatile private var notificationTicket = 0
    private var powerPolicy: SessionPower? = null
    private val power by lazy { getSystemService(PowerManager::class.java) }
    private val cm by lazy { getSystemService(ConnectivityManager::class.java) }
    private val notifications by lazy { getSystemService(NotificationManager::class.java) }
    private val networks = NetworkHandover<Network>(
        later = { action -> worker.schedule({ action() }, 650, TimeUnit.MILLISECONDS) },
        bind = ::bindPath,
        waiting = {
            retry?.cancel(false)
            powerPolicy?.update(false)
            pathChecks.force()
            sampleIn(2)
            VpnState.emit("connecting", request, seconds = elapsed())
            show()
        },
        resume = {
            if (!coreRunning || recovery.pending) scheduleRestart()
            else if (retry?.isDone != false) reportAfterReturn()
        },
        restart = { scheduleRestart() },
    )
    private fun cellular(caps: NetworkCapabilities?) = isCellularPath(
        caps?.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) == true,
        caps?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true,
        caps?.hasTransport(NetworkCapabilities.TRANSPORT_VPN) == true,
    )

    private fun bindPath(n: Network?) {
        bindingFailed = !runCatching {
            setUnderlyingNetworks(n?.let { arrayOf(it) } ?: emptyArray())
        }.getOrDefault(false)
    }

    private fun LinkProperties.usableAddresses() = linkAddresses.map { it.address }
        .filterNot { it.isLinkLocalAddress || it.isLoopbackAddress || it.isAnyLocalAddress }
        .toSet()

    // На некоторых прошивках default callback остаётся на VPN, пока
    // меняется физическая сеть. Проверка не открывает сетевых соединений.
    // Обычно нужен один вызов activeNetwork раз в несколько секунд.
    @Suppress("DEPRECATION")
    private fun checkPath(refreshAddresses: Boolean) {
        if (bindingFailed) bindPath(networks.currentNetwork)
        try {
            networks.inspect(
                active = cm.activeNetwork,
                refreshAddresses = refreshAddresses,
                physical = { network ->
                    cm.getNetworkCapabilities(network)?.takeIf {
                        it.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) &&
                            it.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN) &&
                            !it.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
                    }?.let(::cellular)
                },
                available = { cm.allNetworks.asList() },
                localAddresses = { cm.getLinkProperties(it)?.usableAddresses() },
            )
        } catch (_: RuntimeException) {
            // Отказ системного сервиса не означает разрыв VPN.
        }
    }

    // После остановки службы уже поставленное в очередь событие Android
    // может прийти позже нового connect. У каждого сеанса свой наблюдатель.
    private fun newWatcher() = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(n: Network) {
            worker.execute {
                if (watcher !== this || tun == null) return@execute
                // На Android 7 сообщение со свойствами может запоздать.
                // Снимок берём в очереди службы вне сетевого callback.
                val caps = runCatching { cm.getNetworkCapabilities(n) }.getOrNull()
                if (caps?.hasTransport(NetworkCapabilities.TRANSPORT_VPN) == true) return@execute
                networks.available(n)
                if (caps != null) networks.capabilities(n, cellular(caps))
            }
        }
        override fun onCapabilitiesChanged(n: Network, caps: NetworkCapabilities) {
            val mobile = cellular(caps)
            val vpn = caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
            worker.execute {
                if (watcher !== this || tun == null) return@execute
                if (vpn) networks.lost(n) else networks.capabilities(n, mobile)
            }
        }
        override fun onLinkPropertiesChanged(n: Network, properties: LinkProperties) {
            val addresses = properties.usableAddresses()
            worker.execute {
                if (watcher === this && tun != null) networks.addresses(n, addresses)
            }
        }
        override fun onLost(n: Network) {
            worker.execute { if (watcher === this && tun != null) networks.lost(n) }
        }
    }

    private fun elapsed() = sessionSeconds(startTime, SystemClock.elapsedRealtime())

    private fun reportAfterReturn() {
        sampleIn(1)
        if (VpnState.snapshot["phase"] == "connecting") {
            powerPolicy?.update(true)
            VpnState.emit("connected", request, seconds = elapsed())
            show()
        }
    }

    private fun systemAlwaysOn(): Boolean? = if (Build.VERSION.SDK_INT >= 29) {
        runCatching { isAlwaysOn }.getOrNull()
    } else null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.hasExtra(Automation.TICKET) == true && !Automation.consume(this, intent)) {
            if (!VpnState.active) stopSelf(startId)
            return START_NOT_STICKY
        }
        // Android может прислать запрос Always-on, когда пользователь уже
        // запустил локальные порты. Не забираем их запрос и не гасим сеанс.
        if (VpnState.proxyOnly) {
            stopSelf(startId)
            return START_NOT_STICKY
        }
        // START_STICKY может доставить пустой Intent после выгрузки
        // процесса. Не восстанавливаем явно выключенное подключение.
        if (intent == null && !LastSession.prefs(this).getBoolean("active", false)) {
            stopSelf(startId)
            return START_NOT_STICKY
        }
        if (intent?.action == "stop") {
            // Система могла изменить режим после показа уведомления.
            // Не подменяем управляющие остановки при смене профиля.
            val ticket = if (intent.hasExtra("ticket")) intent.getIntExtra("ticket", 0) else null
            if (!currentNotification(notificationTicket, ticket)) {
                if (!VpnState.active) stopSelf(startId)
                return if (VpnState.active) START_STICKY else START_NOT_STICKY
            }
            val fromSystem = ticket != null || intent.getBooleanExtra("fromTile", false)
            if (VpnState.active && fromSystem && useVpnSettings(systemAlwaysOn(), false, fromSystem)) {
                VpnState.refreshStats?.invoke()
                return START_STICKY
            }
            VpnState.stops.stop(intent.getBooleanExtra("managed", false))
            LastSession.prefs(this).edit().putBoolean("active", false).apply()
            worker.execute { finishSession(null, startId) }
            return START_NOT_STICKY
        }
        if (Build.VERSION.SDK_INT >= 26) {
            notifications.createNotificationChannel(NotificationChannel(
                "vpn", "PVPNASS", NotificationManager.IMPORTANCE_LOW))
        }
        val fresh = if (intent?.action == "connect") VpnState.pending.also {
            VpnState.pending = null
        } else null
        val epoch = intent?.getLongExtra("stopEpoch", VpnState.stops.current) ?: VpnState.stops.current
        // Резервируем сеанс на основном потоке и при запуске с плитки.
        // Иначе Flutter может успеть запустить прокси до первого шага worker.
        VpnState.alwaysOn = systemAlwaysOn()
        if (!VpnState.active) VpnState.emit("connecting", fresh)
        try {
            if (notificationTicket == 0) notificationTicket = SystemClock.elapsedRealtimeNanos().toInt() or 1
            startForeground(1, notification(fresh, ticket = notificationTicket))
        } catch (_: Exception) {
            notificationTicket = 0
            VpnState.emit("error", fresh, "permissionDenied")
            stopSelf(startId)
            return START_NOT_STICKY
        }
        worker.execute {
            if (request != null) {
                lastNotification = null
                show()
                return@execute
            }
            if (!VpnState.stops.accepts(epoch)) {
                finishSession(null, startId)
                return@execute
            }
            try {
                sessionEpoch = epoch
                check(intent?.action != "connect" || fresh != null)
                val r = fresh ?: LastSession.read(this)
                request = r
                VpnState.alwaysOn = systemAlwaysOn()
                VpnState.emit("connecting", r)
                show()
                check(prepare(this) == null)
                VpnState.assets(this)
                val locked = Build.VERSION.SDK_INT < 29 ||
                    runCatching { isLockdownEnabled }.getOrDefault(true)
                val policy = AndroidPolicy.from(r, packageName, locked)
                // Включая восстановление с плитки и после перезагрузки.
                // При переходе между сетями старый TUN сохраняет свой MTU.
                val mtu = if (policy.automatic) AndroidPolicy.autoMtu(this) else policy.mtu
                prepared = requireNotNull(Bridge.prepareVpn(r.getString("config"),
                    policy.mtu.toLong(), mtu.toLong()))
                val builder = Builder().setSession("PVPNASS").setMtu(mtu)
                    .addAddress("172.19.0.1", 30).addAddress("fdfe:dcba:9876::1", 126)
                    .addDnsServer("172.19.0.2")
                    .setConfigureIntent(openApp())
                for (prefix in policy.routes.includes) builder.addRoute(prefix.address, prefix.bits)
                if (Build.VERSION.SDK_INT >= 33) {
                    for (prefix in policy.routes.excludes) {
                        builder.excludeRoute(IpPrefix(prefix.address, prefix.bits))
                    }
                }
                if (Build.VERSION.SDK_INT >= 29) builder.setMetered(r.optBoolean("metered", false))
                val only = policy.mode == "allow"
                if (!only) builder.addDisallowedApplication(packageName)
                for (id in policy.apps) {
                    if (only) builder.addAllowedApplication(id)
                    else builder.addDisallowedApplication(id)
                }
                if (!VpnState.stops.accepts(epoch)) return@execute
                tun = checkNotNull(builder.establish())
                val sessionPower = SessionPower(this, r.optBoolean("wake"), r.optBoolean("screenStop")) {
                    VpnState.stops.stop(managed = false)
                    finishSession(null)
                }
                powerPolicy = sessionPower
                sessionPower.start()
                if (sessionPower.checkScreen()) return@execute
                VpnState.protectionStatus = {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        mapOf("alwaysOn" to isAlwaysOn, "lockdown" to isLockdownEnabled)
                    } else null
                }
                startTime = SystemClock.elapsedRealtime()
                // Сначала регистрируем наблюдение: потеря сети между снимком
                // и стартом Xray иначе останется незамеченной. Собственное
                // приложение исключено из VPN, берём его фактическую сеть.
                val listener = newWatcher()
                watcher = listener
                cm.registerDefaultNetworkCallback(listener)
                val initial = cm.activeNetwork
                val caps = initial?.let { cm.getNetworkCapabilities(it) }
                if (initial == null || caps == null ||
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) {
                    networks.startOffline()
                } else {
                    val addresses = runCatching { cm.getLinkProperties(initial)?.usableAddresses() }
                        .getOrNull().orEmpty()
                    networks.start(initial, cellular(caps), addresses)
                    runCore()
                }
                VpnState.refreshStats = { worker.execute {
                    if (tun != null) {
                        pathChecks.force()
                        sampleIn(0)
                    }
                } }
            } catch (_: android.content.pm.PackageManager.NameNotFoundException) {
                finishSession("appMissing", startId)
            } catch (_: IllegalArgumentException) {
                finishSession("unsupportedProfile", startId)
            } catch (e: Exception) {
                finishSession(if (e.message == "portUnavailable") "portUnavailable"
                    else "connectionFailed", startId)
            }
        }
        return START_STICKY
    }

    private fun currentGroupMode(): GroupMode {
        val caps = networks.network?.let { runCatching { cm.getNetworkCapabilities(it) }.getOrNull() }
            ?: return if (networks.cellular) GroupMode.MOBILE else GroupMode.PROVIDER
        return groupMode(
            cellular = caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR),
            wifi = caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI),
            vpn = caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN),
            metered = !caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED),
            validated = caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED),
            portal = caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_CAPTIVE_PORTAL),
            internet = caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET),
        )
    }

    private fun updateRouteStatus() {
        val status = Bridge.routeStatus()
        if (lastRouteStatus != status) {
            lastRouteStatus = status
            android.util.Log.i("PVPNASS-Session", status)
        }
    }

    private fun runCore() {
        if (!VpnState.stops.accepts(sessionEpoch)) return
        val mode = currentGroupMode()
        val access = AndroidPolicy.proxyAccess(checkNotNull(prepared).access())
        AndroidPolicy.configure(checkNotNull(request))
        checkNotNull(prepared).start(tun!!.fd.toLong(),
            mode != GroupMode.PROVIDER, mode == GroupMode.WATCH_PROVIDER)
        coreRunning = true
        powerPolicy?.update(true)
        VpnState.proxyAccess = access
        if (!VpnState.stops.accepts(sessionEpoch)) return
        // Ожидание сети не должно затереть последнюю рабочую сессию.
        if (!saved) {
            LastSession.save(this, checkNotNull(request))
            saved = true
        }
        lastTime = SystemClock.elapsedRealtime()
        recovery.started(lastTime)
        lastRouteStatus = ""
        updateRouteStatus()
        lastUp = 0
        lastDown = 0
        VpnState.emit("connected", request, seconds = elapsed())
        sampleIn(1)
        show()
    }

    // Держим исходный TUN открытым при смене сети. Ядро работает с дубликатом.
    private fun retryFailure() {
        if (recovery.failed(SystemClock.elapsedRealtime())) scheduleRestart()
        else finishSession("connectionLost")
    }

    private fun scheduleRestart() {
        retry?.cancel(false)
        powerPolicy?.update(false)
        if (!VpnState.stops.accepts(sessionEpoch)) return
        VpnState.emit("connecting", request, seconds = elapsed())
        show()
        retry = worker.schedule({
            if (tun != null && networks.ready && VpnState.stops.accepts(sessionEpoch)) {
                try {
                    if (coreRunning) {
                        VpnState.finishCounters()
                        coreRunning = false
                        VpnState.proxyAccess = null
                        ProxyShare.stop()
                        Bridge.stop()
                    }
                    runCore()
                } catch (e: Exception) {
                    if (e.message == "portUnavailable") finishSession("portUnavailable")
                    else retryFailure()
                }
            }
        }, recovery.delay(SystemClock.elapsedRealtime()), TimeUnit.MILLISECONDS)
    }

    // В фоне остаётся контроль ядра. Секунды и скорость считаем по
    // фактическому интервалу, поэтому при возврате таймер не отстаёт.
    private fun sampleIn(seconds: Long) {
        tick?.cancel(false)
        tick = worker.schedule({
            if (tun == null) return@schedule
            runCatching {
                if (powerPolicy?.checkScreen() == true) return@schedule
                // Один опрос вместе с проверкой сети, без отдельного таймера.
                val interactive = power.isInteractive
                val read = pathChecks.poll(SystemClock.elapsedRealtime(), interactive)
                if (read != PathChecks.Read.SKIP) {
                    val current = systemAlwaysOn()
                    if (current != VpnState.alwaysOn) {
                        VpnState.alwaysOn = current
                        if (VpnState.snapshot["phase"] == "connecting") {
                            VpnState.emit("connecting", request, seconds = elapsed())
                            show()
                        }
                    }
                    checkPath(read == PathChecks.Read.ADDRESSES)
                }
                if (!networks.ready) {
                    sampleIn(if (interactive) 3 else 15)
                    return@schedule
                }
                report()
                if (tun == null) return@schedule
                val watching = lastRouteStatus != "provider"
                if (watching) updateRouteStatus()
                sampleIn(sampleInterval(VpnState.visible, interactive,
                    LastSession.prefs(this).usesSpeed(),
                    selecting = watching && Bridge.selecting(), watching = watching))
            }.onFailure { finishSession("connectionLost") }
        }, seconds, TimeUnit.SECONDS)
    }

    private fun report() {
        if (tun == null || VpnState.snapshot["phase"] != "connected") return
        powerPolicy?.update(true)
        val now = SystemClock.elapsedRealtime()
        val up = Bridge.queryStats(true)
        val down = Bridge.queryStats(false)
        if (up < 0 || down < 0) {
            retryFailure()
            return
        }
        recovery.healthy(now)
        fun rate(delta: Long) = delta.coerceAtLeast(0) * 1000 / (now - lastTime).coerceAtLeast(1) / 1024
        val u = rate(up - lastUp)
        val d = rate(down - lastDown)
        lastTime = now
        lastUp = up
        lastDown = down
        VpnState.emit("connected", request, seconds = sessionSeconds(startTime, now), up = u, down = d,
            sentBytes = up, receivedBytes = down)
        show(u, d)
    }

    private fun release() {
        notificationTicket = 0
        powerPolicy?.close()
        powerPolicy = null
        VpnState.proxyAccess = null
        runCatching { ProxyShare.stop() }
        VpnState.refreshStats = null
        VpnState.protectionStatus = null
        VpnState.alwaysOn = null
        lastNotification = null
        tick?.cancel(false)
        retry?.cancel(false)
        watcher?.let { runCatching { cm.unregisterNetworkCallback(it) } }
        watcher = null
        saved = false
        coreRunning = false
        recovery = RecoveryBudget()
        networks.reset()
        pathChecks.force()
        bindingFailed = false
        if (tun != null) {
            runCatching { Bridge.stop() }
            runCatching { tun?.close() }
        }
        tun = null
        prepared = null
        request = null
    }

    private fun finishSession(error: String?, id: Int? = null) {
        if (request == null && VpnState.proxyOnly) return
        val old = request
        if (coreRunning) VpnState.finishCounters()
        VpnState.emit("disconnecting", old)
        release()
        LastSession.prefs(this).edit().putBoolean("active", false).apply()
        stopForeground(STOP_FOREGROUND_REMOVE)
        if (id == null) stopSelf() else stopSelf(id)
        if (error == null) VpnState.emit("disconnected")
        else VpnState.emit("error", old, error)
    }

    override fun onRevoke() {
        if (VpnState.proxyOnly) return
        VpnState.stops.stop(managed = false)
        worker.execute { finishSession("permissionDenied") }
    }
    override fun onDestroy() {
        worker.execute {
            if (request != null) {
                if (coreRunning) VpnState.finishCounters()
                release()
                VpnState.emit("disconnected")
            }
        }
        super.onDestroy()
    }

    private fun openApp() = VpnWidget.shortcut(this, false)
    private fun show(up: Long? = null, down: Long? = null) {
        val prefs = LastSession.prefs(this)
        val speed = prefs.usesSpeed()
        val next = listOf(VpnState.snapshot["phase"], request?.optLong("node"), VpnState.alwaysOn,
            if (speed) up else null, if (speed) down else null,
            prefs.getBoolean("android.showSpeed", true),
            prefs.getBoolean("android.showSpeedIcon", false),
            prefs.getBoolean("android.showServer", true),
            prefs.getBoolean("android.showDelay", false),
            prefs.getBoolean("android.showSwitch", true))
        if (next == lastNotification) return
        // Первичный startForeground обязателен. Ошибка последующего
        // обновления цифр в шторке не должна завершить работающий VPN.
        if (refreshNotification { notifications.notify(1, notification(request, up, down, notificationTicket)) }) {
            lastNotification = next
        }
    }
}
