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
    private var settings: TunnelSettings? = null
    @Volatile private var held = false
    @Volatile private var destroyed = false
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
    private var sticky = false
    private val events get() = AndroidBackground.events
    private val wifiNotice by lazy { WifiNotice(applicationContext) }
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
            events.record(BackgroundEvent.OFFLINE)
            ReserveHealth.interrupt()
            VpnState.plans.paused()
            WifiNotice.dismiss(this)
            retry?.cancel(false)
            powerPolicy?.update(false)
            pathChecks.force()
            sampleIn(2)
            VpnState.emit("connecting", request, seconds = elapsed(), expectedEpoch = sessionEpoch)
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

    private fun NetworkCapabilities.reserve() = ReserveNetwork(
        wifi = hasTransport(NetworkCapabilities.TRANSPORT_WIFI),
        cellular = hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR),
        vpn = hasTransport(NetworkCapabilities.TRANSPORT_VPN) ||
            !hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN),
        validated = hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED),
        internet = hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET),
        portal = hasCapability(NetworkCapabilities.NET_CAPABILITY_CAPTIVE_PORTAL),
    )

    // Проверяем только текущий физический маршрут. Для паузы на Wi-Fi
    // не нужны SSID, геолокация, пробы сайтов или отдельная фоновая задача.
    private fun usable(network: Network, recovering: Boolean) = runCatching {
        networks.ready && !bindingFailed && networks.network == network &&
            cm.activeNetwork == network &&
            cm.getNetworkCapabilities(network)?.reserve()?.allows(recovering) == true
    }.getOrDefault(false)

    // Проверка по запросу работает только поверх этого TUN. Не читаем имена
    // Wi-Fi, адреса сайтов пользователя или содержимое передаваемых пакетов.
    private fun reserveSample(): ReserveFrame? {
        if (held || !saved || !accepts() || !coreRunning || retry?.isDone == false ||
            VpnState.cleanup.failed || VpnState.plans.armed || VpnState.proxyAccess != null ||
            !VpnState.visible || !power.isInteractive || ReserveHealth.updating ||
            AndroidBackground.descriptor(tun) != true) return null
        val state = VpnState.snapshot
        if (state["phase"] != "connected" || state["error"] != null ||
            state["stopEpoch"] != sessionEpoch || ReleaseHttp.route(state) != InstallPolicy.Route.XRAY) {
            return null
        }
        val network = networks.network?.takeIf { usable(it, false) } ?: return null
        val sent = Bridge.reserveBytes(true)
        val received = Bridge.reserveBytes(false)
        if (sent < 0L || received < 0L) return null
        return ReserveFrame(state["node"] as? Long ?: return null,
            state["sessionSeq"] as? Long ?: return null, sessionEpoch,
            VpnState.plans.revision, ReleaseHttp.generation(), ReserveHealth.conditions,
            network, sent, received)
    }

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
                if (networks.network != n) {
                    ReserveHealth.interrupt()
                    VpnState.plans.paused()
                }
                networks.available(n)
                if (caps != null) networks.capabilities(n, cellular(caps))
            }
        }
        override fun onCapabilitiesChanged(n: Network, caps: NetworkCapabilities) {
            val mobile = cellular(caps)
            val vpn = caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
            worker.execute {
                if (watcher !== this || tun == null) return@execute
                if (VpnState.plans.armed && !caps.reserve().allows(false)) {
                    VpnState.plans.interrupted(n)
                }
                if (networks.network == n && !caps.reserve().allows(false)) ReserveHealth.interrupt()
                if (vpn) networks.lost(n) else networks.capabilities(n, mobile)
            }
        }
        override fun onLinkPropertiesChanged(n: Network, properties: LinkProperties) {
            val addresses = properties.usableAddresses()
            worker.execute {
                if (watcher === this && tun != null) {
                    if (networks.network == n) ReserveHealth.interrupt()
                    networks.addresses(n, addresses)
                }
            }
        }
        override fun onLost(n: Network) {
            worker.execute {
                if (watcher !== this || tun == null) return@execute
                VpnState.plans.interrupted(n)
                if (networks.network == n) ReserveHealth.interrupt()
                networks.lost(n)
            }
        }
    }

    private fun elapsed() = sessionSeconds(startTime, SystemClock.elapsedRealtime())

    private fun accepts(epoch: Long = sessionEpoch) =
        !destroyed && VpnState.stops.accepts(epoch)

    private fun reportAfterReturn() {
        sampleIn(1)
        if (VpnState.snapshot["phase"] == "connecting") {
            if (!checkInterface() || !accepts()) return
            if (!coreRunning || !Bridge.isRunning()) {
                retryFailure()
                return
            }
            powerPolicy?.update(true)
            VpnState.emit("connected", request, seconds = elapsed(), expectedEpoch = sessionEpoch)
            show()
        }
    }

    private fun systemAlwaysOn(): Boolean? = if (Build.VERSION.SDK_INT >= 29) {
        runCatching { isAlwaysOn }.getOrNull()
    } else null

    private fun systemLockdown(): Boolean? = if (Build.VERSION.SDK_INT >= 29) {
        runCatching { isLockdownEnabled }.getOrNull()
    } else null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // Повторная команда Always-on не должна сбросить блокировку.
        if (held && intent?.action != "stop") return START_NOT_STICKY
        if (VpnState.cleanup.failed && !held) {
            stopSelf(startId)
            return START_NOT_STICKY
        }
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
            val managed = intent.getBooleanExtra("managed", false)
            VpnState.stop(managed)
            if (!managed) events.record(BackgroundEvent.STOPPED)
            LastSession.prefs(this).edit().putBoolean("active", false).apply()
            worker.execute { finishSession(null, startId) }
            return START_NOT_STICKY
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
            if (Build.VERSION.SDK_INT >= 26) {
                notifications.createNotificationChannel(NotificationChannel(
                    "vpn", "PVPNASS", NotificationManager.IMPORTANCE_LOW))
            }
            if (notificationTicket == 0) notificationTicket = SystemClock.elapsedRealtimeNanos().toInt() or 1
            startForeground(1, notification(fresh, ticket = notificationTicket))
            VpnState.widgetStop = runCatching { stopAction(notificationTicket) }.getOrNull()
            VpnWidget.changed(applicationContext)
        } catch (_: Exception) {
            notificationTicket = 0
            events.record(BackgroundEvent.START_FAILED)
            VpnState.emit("error", fresh, "connectionFailed")
            stopSelf(startId)
            return START_NOT_STICKY
        }
        worker.execute {
            if (request != null) {
                lastNotification = null
                show()
                return@execute
            }
            if (!accepts(epoch)) {
                finishSession(null, startId)
                return@execute
            }
            try {
                sessionEpoch = epoch
                sticky = intent == null
                if ((sticky || intent?.action == "boot") && !LastSession.canResume(this, sticky)) {
                    events.record(BackgroundEvent.RESTORE_SKIPPED)
                    return@execute finishSession(null, startId)
                }
                check(intent?.action != "connect" || fresh != null)
                val r = fresh ?: LastSession.read(this)
                request = r
                VpnState.alwaysOn = systemAlwaysOn()
                VpnState.emit("connecting", r, expectedEpoch = sessionEpoch)
                show()
                if (!VpnAdmission.canStart(this)) return@execute finishSession("otherVpn", startId)
                if (prepare(this) != null) return@execute finishSession("permissionDenied", startId)
                VpnState.assets(this, starting = true)
                val lockdown = systemLockdown()
                val policy = AndroidPolicy.from(r, packageName, lockdown != false)
                // Включая восстановление с плитки и после перезагрузки.
                // При переходе между сетями старый TUN сохраняет свой MTU.
                val mtu = if (policy.automatic) AndroidPolicy.autoMtu(this) else policy.mtu
                prepared = requireNotNull(Bridge.prepareVpn(r.getString("config"),
                    policy.mtu.toLong(), mtu.toLong()))
                settings = policy.settings(this, r, mtu, VpnState.alwaysOn, lockdown)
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
                if (!VpnAdmission.canStart(this)) return@execute finishSession("otherVpn", startId)
                if (!accepts(epoch)) return@execute
                tun = checkNotNull(builder.establish())
                startTime = SystemClock.elapsedRealtime()
                if (!accepts()) return@execute
                VpnState.switchVpn = { switchServer(it) }
                ReserveHealth.sample = ::reserveSample
                // Снимок читается в этой же очереди. Закрытое окно не владеет
                // ни интерфейсом, ни ядром и не влияет на срок их жизни.
                VpnState.background = {
                    mapOf("tun" to AndroidBackground.descriptor(tun),
                        "core" to (coreRunning && Bridge.isRunning()).takeUnless { VpnState.cleanup.failed },
                        // При удержании отключено наблюдение за сетью. Это
                        // не свидетельствует об отсутствии связи на телефоне.
                        "network" to networks.ready.takeUnless { held || it && bindingFailed })
                }
                VpnState.protectionStatus = {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        mapOf("alwaysOn" to isAlwaysOn, "lockdown" to isLockdownEnabled)
                    } else null
                }
                VpnState.appPolicy = {
                    if (accepts() && !held && coreRunning && Bridge.isRunning() &&
                        AndroidBackground.descriptor(tun) == true) settings else null
                }
                VpnState.refreshStats = { worker.execute {
                    if (tun != null && accepts()) {
                        pathChecks.force()
                        sampleIn(0)
                    }
                } }
                AndroidBackground.observeNotifications(this) {
                    lastNotification = null
                    show()
                }
                val sessionPower = SessionPower(this, r.optBoolean("wake"), r.optBoolean("screenStop")) {
                    VpnState.stop(managed = false)
                    events.record(BackgroundEvent.SCREEN_STOP)
                    finishSession(null)
                }
                powerPolicy = sessionPower
                sessionPower.start()
                if (sessionPower.checkScreen()) return@execute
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
            } catch (_: android.content.pm.PackageManager.NameNotFoundException) {
                handleStartFailure("appMissing", startId)
            } catch (_: IllegalArgumentException) {
                handleStartFailure("unsupportedProfile", startId)
            } catch (e: Exception) {
                handleStartFailure(if (e.message == "portUnavailable") "portUnavailable"
                    else "connectionFailed", startId)
            }
        }
        return START_STICKY
    }

    private fun handleStartFailure(reason: String, startId: Int? = null, recovering: Boolean = false) {
        when (failedStart(accepts(), tun != null, recovering, reason == "portUnavailable")) {
            // Ручная остановка, отзыв разрешения или уничтожение службы уже
            // поставили собственное завершение в очередь.
            StartFailure.STOPPING -> return
            StartFailure.FINISH -> finishSession(reason, startId)
            StartFailure.HOLD -> {
                if (!recovering) events.record(BackgroundEvent.START_FAILED)
                holdTunnel()
            }
            StartFailure.RETRY -> if (stopCore()) retryFailure() else holdTunnel(stopped = true)
        }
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

    private class SessionProfile(val request: JSONObject, val prepared: Profile)

    // Исполняется только в очереди открытого TUN. Одна попытка, даже если
    // профиль перестал подходить. При отказе проверки рабочее ядро не трогаем.
    private fun tryReserve(recovering: Boolean): Boolean {
        val plans = VpnState.plans
        if (!plans.armed || !saved || !accepts() || held || VpnState.cleanup.failed) return false
        if (!recovering && VpnState.snapshot["phase"] != "connected") return false
        val network = networks.network
        val physical = network?.takeIf { usable(it, recovering) }
        val source = request?.optLong("node") ?: return false
        val now = SystemClock.elapsedRealtime()
        val ticket = plans.candidate(source, sessionEpoch, physical, now,
            System.currentTimeMillis(), lost = recovering) ?: return false
        if (physical == null) return false
        val command = SwitchRequest(ticket.payload, source,
            VpnState.snapshot["sessionSeq"] as? Long ?: return false, sessionEpoch,
            restore = !recovering, validateOnly = false, deadline = now + 15_000L)
        val error = try {
            switchServer(command, ticket, physical, recovering)
        } catch (_: Exception) {
            "connectionFailed"
        }
        if (error != null) {
            plans.claim(ticket)
            if (accepts()) events.record(BackgroundEvent.SWITCH_FAILED)
            return held || !accepts()
        }
        events.record(if (recovering) BackgroundEvent.SWITCH_RECOVERED else BackgroundEvent.SWITCH_WIFI)
        return true
    }

    // Вызов только из VpnState.worker. Проверку повторяем после диалога
    // Flutter. За это время могли смениться приложения, сеть или настройки.
    private fun switchServer(command: SwitchRequest,
                             auto: SessionSwitchPlans.Ticket<JSONObject>? = null,
                             physical: Network? = null, recovering: Boolean = false): String? {
        val original = tun ?: return "selectionChanged"
        val opened = settings ?: return "selectionChanged"
        val previous = SessionProfile(request ?: return "selectionChanged",
            prepared ?: return "selectionChanged")
        val r = command.profile
        val proof = if (r.has("reserveProof")) {
            val plan = command.plan ?: return "selectionChanged"
            val id = (r.remove("reserveProof") as? Number)?.toLong() ?: return "selectionChanged"
            if (plan.wifiMinutes != 0 || plan.recover || plan.expires < 0 || auto != null ||
                !command.validateOnly || r.optBoolean("profile") != previous.request.optBoolean("profile")) {
                return "selectionChanged"
            }
            ReserveProof(id, command.previous, r.getLong("node"), command.session,
                command.epoch, plan.revision)
        } else null
        fun active() = original === tun && !held && sessionEpoch == command.epoch &&
            accepts(command.epoch)
        fun allowed() = auto == null || (physical != null && usable(physical, recovering) &&
            (auto.choice.expires == 0L || auto.choice.expires > System.currentTimeMillis()))
        fun ready() = active() && !VpnState.cleanup.failed && networks.ready && allowed() &&
            previous.request.optLong("node") == command.previous &&
            (if (recovering) auto != null && saved && recovery.pending
            else coreRunning && retry?.isDone != false && Bridge.isRunning() && VpnState.snapshot.let {
                it["phase"] == "connected" && it["node"] == command.previous &&
                    it["sessionSeq"] == command.session
            }) && SystemClock.elapsedRealtime() < command.deadline
        if (!ready()) return "selectionChanged"
        if (r.optString("mode") == "proxy") return "networkConflict"
        // Переключаем ядро на том же TUN. Повторный prepare может отозвать
        // право у VPN, который пользователь уже выбрал в другой программе.
        if (AndroidBackground.descriptor(original) != true) return "switchUnconfirmed"
        val lockdown = systemLockdown()
        val alwaysOn = systemAlwaysOn()
        if (Build.VERSION.SDK_INT >= 29 && (lockdown == null || alwaysOn == null)) {
            return "networkConflict"
        }
        val next = AndroidPolicy.from(r, packageName, lockdown != false)
        val mtu = if (next.automatic) opened.mtu else next.mtu
        val profile = Bridge.prepareVpn(r.getString("config"), next.mtu.toLong(), mtu.toLong())
            ?: return "unsupportedProfile"
        if (!opened.compatible(next.settings(this, r, mtu, alwaysOn, lockdown))) {
            return "networkConflict"
        }
        val local = AndroidPolicy.proxyAccess(profile.access())
        if ((auto != null || command.plan != null) &&
            (local != null || VpnState.proxyAccess != null)) return "networkConflict"
        if (proof == null) command.plan?.let { plan ->
            val references = buildSet {
                for (value in listOf(previous.request, r)) {
                    add(value.getLong("node"))
                    val ids = value.optJSONArray("selectorIds") ?: continue
                    for (i in 0 until ids.length()) add(ids.getLong(i))
                }
            }
            val choice = SwitchChoice(command.previous, r.getLong("node"), sessionEpoch,
                plan.wifiMinutes, plan.recover, plan.expires, references)
            if (!saved || !ready() || (plan.expires != 0L && plan.expires <= System.currentTimeMillis()) ||
                !VpnState.plans.arm(choice, r, plan.revision)) return "selectionChanged"
            // Если телефон уже на Wi-Fi, отсчёт начинается с согласия.
            tryReserve(recovering = false)
            return null
        }
        if (command.validateOnly && proof == null) return if (ready()) null else "selectionChanged"
        if (r.getLong("node") == command.previous) return "selectionChanged"
        if (!checkInterface() || powerPolicy?.checkScreen() == true || !ready()) {
            return "selectionChanged"
        }
        if (alwaysOn != systemAlwaysOn() || lockdown != systemLockdown()) return "networkConflict"
        val target = SessionProfile(r, profile)
        val priorSaved = saved
        val checked = if (proof == null) null else ReserveHealth.claim(proof) ?: return "selectionChanged"
        fun validCheck() = checked == null || (ReserveHealth.valid(checked) && power.isInteractive &&
            usable(checked.network as Network, false) && command.plan?.expires?.let {
                it == 0L || it > System.currentTimeMillis()
            } == true)
        if (!validCheck()) return "selectionChanged"
        synchronized(VpnState) {
            if (!active()) return "selectionChanged"
            if (checked != null && (!ReserveHealth.valid(checked) ||
                    VpnState.plans.revision != checked.revision ||
                    ReleaseHttp.generation() != checked.route)) return "selectionChanged"
            if (auto == null) VpnState.plans.clear()
            else if (!VpnState.plans.claim(auto)) return "selectionChanged"
            VpnState.emit("connecting", previous.request, seconds = elapsed(), expectedEpoch = sessionEpoch)
        }
        tick?.cancel(false)
        retry?.cancel(false)
        show()
        return replaceCore(previous, target, command.restore || checked != null, ::active,
            stop = ::stopCore,
            start = { selected ->
                prepared = selected.prepared
                request = selected.request
                saved = selected === previous && priorSaved
                if (selected === target) {
                    check(SystemClock.elapsedRealtime() < command.deadline)
                    check(alwaysOn == systemAlwaysOn() && lockdown == systemLockdown())
                    check(allowed() && validCheck())
                }
                runCore(if (selected === target) command.deadline else null,
                    temporary = (auto != null || checked != null) && selected === target)
            },
            block = {
                request = previous.request
                prepared = previous.prepared
                holdTunnel(stopped = true)
            })
    }

    private fun runCore(changeDeadline: Long? = null, temporary: Boolean = false) {
        if (held || !accepts()) return
        if (!checkInterface()) return
        val mode = currentGroupMode()
        val access = AndroidPolicy.proxyAccess(checkNotNull(prepared).access())
        AndroidPolicy.configure(checkNotNull(request))
        if (!accepts()) return
        // AndroidTun дублирует fd при успехе, а при ошибке SetNonblock
        // закрывает переданный номер. Оригинал службы не отдаём в JNI.
        ParcelFileDescriptor.dup(checkNotNull(tun).fileDescriptor).use { fd ->
            checkNotNull(prepared).start(fd.fd.toLong(),
                mode != GroupMode.PROVIDER, mode == GroupMode.WATCH_PROVIDER)
        }
        check(Bridge.isRunning())
        coreRunning = true
        if (!accepts()) return
        if (changeDeadline != null) check(SystemClock.elapsedRealtime() < changeDeadline)
        powerPolicy?.update(true)
        VpnState.proxyAccess = access
        if (!accepts()) return
        // Ожидание сети не должно затереть последнюю рабочую сессию.
        if (!saved) {
            // Разовая цель не заменяет выбранный профиль и не переносится
            // на следующий запуск службы или перезагрузку устройства.
            if (temporary) LastSession.prefs(this).edit().putBoolean("active", false).apply()
            else LastSession.save(this, checkNotNull(request), sticky)
            saved = true
        }
        if (!accepts()) return
        lastTime = SystemClock.elapsedRealtime()
        recovery.started(lastTime)
        lastRouteStatus = ""
        updateRouteStatus()
        lastUp = 0
        lastDown = 0
        if (changeDeadline != null) {
            // Старая кнопка в шторке не должна выключить уже другой сервер.
            notificationTicket += 2
            VpnState.widgetStop = runCatching { stopAction(notificationTicket) }.getOrNull()
            lastNotification = null
        }
        if (!accepts()) return
        events.record(BackgroundEvent.STARTED)
        VpnState.emit("connected", request, seconds = elapsed(), expectedEpoch = sessionEpoch)
        // Отказ при показе необязательной подсказки не завершает туннель.
        refreshNotification {
            wifiNotice.connected(networks.network?.let { cm.getNetworkCapabilities(it) })
        }
        sampleIn(1)
        show()
    }

    // Один учёт на экземпляр ядра. Ошибка stop оставляет сеанс без права
    // запускать другое ядро до нового процесса, но не закрывает TUN.
    private fun stopCore(): Boolean {
        runCatching { powerPolicy?.update(false) }
        if (coreRunning) VpnState.finishCounters()
        coreRunning = false
        VpnState.proxyAccess = null
        runCatching { ProxyShare.stop() }
        return VpnState.cleanup.release({ Bridge.stop() })
    }

    // При сбое первого запуска или исчерпании попыток восстановления
    // оставляем маршруты Android в TUN до явной остановки.
    private fun holdTunnel(stopped: Boolean = false) {
        ReserveHealth.sample = null
        ReserveHealth.interrupt()
        if (tun == null || held || !accepts()) return
        held = true
        VpnState.plans.clear()
        VpnState.switchVpn = null
        tick?.cancel(false)
        retry?.cancel(false)
        watcher?.let { runCatching { cm.unregisterNetworkCallback(it) } }
        watcher = null
        networks.reset()
        if (!stopped) stopCore()
        LastSession.prefs(this).edit().putBoolean("active", false).apply()
        if (VpnState.cleanup.failed) events.record(BackgroundEvent.CLEANUP_FAILED)
        else events.record(BackgroundEvent.CORE_LOST)
        if (!checkInterface() || !accepts()) return
        showHeld()
        sampleIn(15)
    }

    private fun showHeld() {
        val error = if (VpnState.cleanup.failed) "cleanupFailed" else "trafficBlocked"
        val message = if (VpnState.cleanup.failed) R.string.vpn_stop_uncertain else R.string.vpn_held
        VpnState.emit("connecting", request, error, seconds = elapsed(), status = getString(message),
            expectedEpoch = sessionEpoch)
        show()
    }

    // Держим исходный TUN открытым при смене сети. Ядро работает с дубликатом.
    private fun retryFailure() {
        if (held || !accepts()) return
        events.record(BackgroundEvent.CORE_LOST)
        if (recovery.failed(SystemClock.elapsedRealtime())) scheduleRestart()
        else if (!tryReserve(recovering = true)) holdTunnel()
    }

    private fun scheduleRestart() {
        if (held) return
        retry?.cancel(false)
        powerPolicy?.update(false)
        if (!accepts()) return
        events.record(BackgroundEvent.RETRY)
        VpnState.emit("connecting", request, seconds = elapsed(), expectedEpoch = sessionEpoch)
        show()
        retry = worker.schedule({
            if (!held && tun != null && networks.ready && accepts()) {
                val recovering = saved
                try {
                    if (coreRunning && !stopCore()) {
                        holdTunnel(stopped = true)
                        return@schedule
                    }
                    runCore()
                } catch (e: Exception) {
                    handleStartFailure(if (e.message == "portUnavailable") "portUnavailable"
                        else "connectionFailed", recovering = recovering)
                }
            }
        }, recovery.delay(SystemClock.elapsedRealtime()), TimeUnit.MILLISECONDS)
    }

    private fun checkInterface(): Boolean {
        // Если прошивка не предоставила результат poll, не отключаем VPN.
        // Закрытый дескриптор уже не годится и для перезапуска Xray.
        if (AndroidBackground.descriptor(tun) != false) return true
        events.record(BackgroundEvent.TUN_LOST)
        finishSession("connectionLost")
        return false
    }

    // В фоне остаётся контроль ядра. Секунды и скорость считаем по
    // фактическому интервалу, поэтому при возврате таймер не отстаёт.
    private fun sampleIn(seconds: Long) {
        tick?.cancel(false)
        tick = worker.schedule({
            if (tun == null) return@schedule
            runCatching {
                if (powerPolicy?.checkScreen() == true) return@schedule
                if (held) {
                    if (!checkInterface() || !accepts()) return@schedule
                    VpnState.alwaysOn = systemAlwaysOn()
                    showHeld()
                    sampleIn(15)
                    return@schedule
                }
                // Один опрос вместе с проверкой сети, без отдельного таймера.
                val interactive = power.isInteractive
                val read = pathChecks.poll(SystemClock.elapsedRealtime(), interactive)
                if (read != PathChecks.Read.SKIP) {
                    if (!checkInterface()) return@schedule
                    val current = systemAlwaysOn()
                    if (current != VpnState.alwaysOn) {
                        VpnState.alwaysOn = current
                        if (VpnState.snapshot["phase"] == "connecting") {
                            VpnState.emit("connecting", request, seconds = elapsed(),
                                expectedEpoch = sessionEpoch)
                            show()
                        }
                    }
                    checkPath(read == PathChecks.Read.ADDRESSES)
                }
                if (tun == null || !accepts()) return@schedule
                if (!networks.ready) {
                    sampleIn(if (interactive) 3 else 15)
                    return@schedule
                }
                report()
                if (tun == null || held) return@schedule
                if (read != PathChecks.Read.SKIP && tryReserve(recovering = false)) return@schedule
                val watching = lastRouteStatus != "provider"
                if (watching) updateRouteStatus()
                sampleIn(sampleInterval(VpnState.visible, interactive,
                    LastSession.prefs(this).usesSpeed(),
                    selecting = watching && Bridge.selecting(), watching = watching))
            }.onFailure {
                if (held) sampleIn(15) else holdTunnel()
            }
        }, seconds, TimeUnit.SECONDS)
    }

    private fun report() {
        if (tun == null || VpnState.snapshot["phase"] != "connected" ||
            !accepts()) return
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
            sentBytes = up, receivedBytes = down, expectedEpoch = sessionEpoch)
        show(u, d)
    }

    private fun release() {
        ReserveHealth.sample = null
        ReserveHealth.interrupt()
        VpnState.plans.clear()
        VpnState.switchVpn = null
        held = false
        settings = null
        notificationTicket = 0
        VpnState.widgetStop = null
        wifiNotice.close()
        powerPolicy?.close()
        powerPolicy = null
        VpnState.proxyAccess = null
        runCatching { ProxyShare.stop() }
        VpnState.refreshStats = null
        VpnState.protectionStatus = null
        VpnState.appPolicy = null
        VpnState.background = null
        VpnState.reviewNotifications = null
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
        if (tun != null) VpnState.cleanup.release(
            core = { Bridge.stop() },
            tunnel = { tun?.close() },
        )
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

    override fun onTaskRemoved(rootIntent: Intent?) {
        // Удаление карточки из недавних не является командой отключения.
        if (VpnState.background != null && !VpnState.proxyOnly) events.record(BackgroundEvent.REMOVED)
        super.onTaskRemoved(rootIntent)
    }

    override fun onRevoke() {
        if (VpnState.proxyOnly) return
        VpnState.stop(managed = false)
        // Закрываем доступ прежнему маршруту сразу, до очереди освобождения
        // TUN. Отзыв действующего VPN отличается от отказа до первого старта.
        VpnState.currentSnapshot()
        events.record(BackgroundEvent.REVOKED)
        LastSession.prefs(this).edit().putBoolean("active", false).apply()
        worker.execute { finishSession("permissionRevoked") }
    }
    override fun onDestroy() {
        destroyed = true
        worker.execute {
            if (request != null) {
                events.record(BackgroundEvent.DESTROYED)
                if (coreRunning) VpnState.finishCounters()
                release()
                if (VpnState.cleanup.failed) {
                    LastSession.prefs(this).edit().putBoolean("active", false).apply()
                }
                VpnState.emit("disconnected")
            }
        }
        super.onDestroy()
    }

    private fun openApp() = VpnWidget.shortcut(this, false)
    private fun show(up: Long? = null, down: Long? = null) {
        val prefs = LastSession.prefs(this)
        val speed = prefs.usesSpeed()
        val next = listOf(VpnState.snapshot["phase"], VpnState.snapshot["error"],
            request?.optLong("node"), VpnState.alwaysOn,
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
        } else events.record(BackgroundEvent.NOTIFY_FAILED)
    }
}
