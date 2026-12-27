package online.pvpnass.client

import java.net.InetAddress

// В прошивке может быть недоступна служба уведомлений. Не маскируем
// фатальные ошибки VM и не перехватываем ошибку самого startForeground.
internal inline fun refreshNotification(update: () -> Unit): Boolean = try {
    update()
    true
} catch (_: RuntimeException) {
    false
}

// Смена сети перезапускает ядро, но не завершает сеанс Android.
internal fun sessionSeconds(start: Long, now: Long) = (now - start).coerceAtLeast(0L) / 1000L

// Увеличивать только при несовместимых изменениях правил сборки профиля.
internal const val PROFILE_REVISION = 1
internal fun canRestoreProfile(node: Long, revision: Int) =
    node >= 0 && revision == PROFILE_REVISION

// Восстановление всегда относится к сохранённому VPN. Для остановки
// важен запущенный сеанс, даже если пользователь уже сменил настройку.
internal fun targetProxy(action: String, pendingMode: String?, activeProxy: Boolean) = when (action) {
    "connect" -> pendingMode == "proxy"
    "stop" -> activeProxy
    else -> false
}

internal fun isActivePhase(phase: Any?) = phase == "connecting" ||
    phase == "connected" || phase == "disconnecting"

// Короткий успешный start сам по себе ещё не доказывает восстановление.
// Иначе «запуск → счётчики недоступны» повторяется без верхней границы.
internal class RecoveryBudget {
    private var failures = 0
    private var retryAt = 0L
    private var startedAt: Long? = null
    val pending get() = startedAt == null && failures > 0

    fun started(now: Long) {
        startedAt = now
        retryAt = 0
    }

    fun healthy(now: Long) {
        if (now - (startedAt ?: return) >= 30_000L) failures = 0
    }

    fun failed(now: Long): Boolean {
        startedAt = null
        if (++failures > 4) return false
        retryAt = now + (1000L shl (failures - 1))
        return true
    }

    fun delay(now: Long) = (retryAt - now).coerceAtLeast(0L)
}

// Плитка и уведомление могут остановить VPN, когда Flutter уже получил
// подтверждение остановки для смены сервера. Не исполняем старый запрос.
internal class StopGeneration {
    private val counter = java.util.concurrent.atomic.AtomicLong()
    val current get() = counter.get()
    fun stop(managed: Boolean) { if (!managed) counter.incrementAndGet() }
    fun accepts(epoch: Long?) = epoch == null || epoch == current
}

// Оценка по локальному каналу, без отправки пакетов. 80 байт запаса на
// инкапсуляцию. Нижняя граница совпадает с минимальным MTU IPv6.
internal fun tunnelMtu(link: Int?, networkInterface: Int?): Int {
    val size = listOfNotNull(link, networkInterface).filter { it in 1..65535 }.minOrNull()
    return if (size == null) 1280 else (size - 80).coerceIn(1280, 1500)
}

internal fun validPolicy(mtu: Int, mode: String, apps: List<String>, own: String,
                         automatic: Boolean = false): Boolean {
    val validMtu = if (automatic) mtu in 1280..1500 else mtu in setOf(1280, 1380, 1400, 1420, 1500)
    if (!validMtu || apps.any { it.isBlank() || it == own }) {
        return false
    }
    return when (mode) {
        "all" -> apps.isEmpty()
        "allow" -> apps.isNotEmpty()
        "deny" -> true
        else -> false
    }
}

// Во время короткого подбора мобильного выхода не ждём очередного
// обновления уведомления. При погашенном экране экономим батарею.
internal fun sampleInterval(visible: Boolean, interactive: Boolean, speed: Boolean,
    selecting: Boolean = false, watching: Boolean = false): Long = when {
    // В мобильной группе мост ждёт 6 с и отбрасывает попытку старше
    // 12 с. Обычный фоновый интервал 15 с пропускал это окно целиком.
    !interactive && selecting -> 6L
    !interactive -> 15L
    visible -> 1L
    selecting -> 2L
    speed || watching -> 5L
    else -> 15L
}

// Тариф и признак VALIDATED не определяют тип сети. У VPN и Wi-Fi
// может быть несколько транспортов сразу, поэтому не угадываем их тип.
internal fun isCellularPath(cellular: Boolean, wifi: Boolean, vpn: Boolean) =
    cellular && !wifi && !vpn

// Независимо от типа транспорта выбираем режим группы один раз при
// старте ядра. Изменения VALIDATED сами по себе не перезапускают VPN.
internal enum class GroupMode { PROVIDER, WATCH_PROVIDER, MOBILE }

internal fun groupMode(
    cellular: Boolean, wifi: Boolean, vpn: Boolean, metered: Boolean,
    validated: Boolean, portal: Boolean, internet: Boolean,
): GroupMode = when {
    vpn || portal || !internet -> GroupMode.PROVIDER
    isCellularPath(cellular, wifi, vpn) ->
        if (validated) GroupMode.WATCH_PROVIDER else GroupMode.MOBILE
    wifi && !cellular && metered && !validated -> GroupMode.WATCH_PROVIDER
    else -> GroupMode.PROVIDER
}

// Используем уже существующие отсчёты статистики. После сна нужна одна
// сверка адресов, даже если ОС не прислала onLinkPropertiesChanged.
internal class PathChecks {
    enum class Read { SKIP, NETWORK, ADDRESSES }
    private var next = 0L
    private var screenOn = true

    fun force() { next = 0L }

    fun poll(now: Long, interactive: Boolean): Read {
        val woke = !screenOn && interactive
        screenOn = interactive
        if (!woke && now < next) return Read.SKIP
        // Если процесс проспал всю паузу, отсчёта с выключенным экраном
        // могло не быть. Штатный интервал статистики не превышает 15 с.
        val refresh = next == 0L || woke || (interactive && now - next >= 20_000)
        next = now + 2_500
        return if (refresh) Read.ADDRESSES else Read.NETWORK
    }
}

// Все вызовы, включая отложенные, выполняются на одном потоке службы.
// Устаревший таймер не должен перезапускать ядро следующего сеанса.
internal class NetworkHandover<T : Any>(
    private val later: (() -> Unit) -> Unit,
    private val bind: (T?) -> Unit,
    private val waiting: () -> Unit,
    private val resume: () -> Unit,
    private val restart: () -> Unit,
) {
    private data class Path<T>(
        val network: T,
        val cellular: Boolean,
        val addresses: Set<InetAddress> = emptySet(),
    )
    private var current: Path<T>? = null
    private var settled: Path<T>? = null
    val cellular get() = settled?.cellular == true
    val network get() = settled?.network
    val currentNetwork get() = current?.network
    val ready get() = !cold && current != null && current == settled
    private var cold = false
    private var revision = 0L

    // Снимок перед первым запуском, включая восстановление из плитки.
    fun start(network: T, cellular: Boolean, addresses: Set<InetAddress> = emptySet()) {
        revision++
        cold = false
        current = Path(network, cellular, addresses)
        settled = current
        bind(network)
    }

    // Первый запуск без сети: не сигнализируем «подключено», не запускаем
    // профиль для Wi-Fi и не расходуем попытки восстановления впустую.
    fun startOffline() {
        reset()
        cold = true
        bind(null)
        waiting()
    }

    fun available(network: T) {
        if (current?.network == network) return
        update(settled?.takeIf { it.network == network } ?: Path(network, cellular))
    }

    fun capabilities(network: T, cellular: Boolean) {
        val path = current?.takeIf { it.network == network } ?: return
        update(path.copy(cellular = cellular))
    }

    // DHCP может поменять адрес, сохранив тот же Network. Сравниваем
    // множества: перестановка адресов и первое сообщение не повод для рестарта.
    fun addresses(network: T, addresses: Set<InetAddress>) {
        val path = current?.takeIf { it.network == network } ?: return
        if (addresses.isEmpty() || path.addresses == addresses) return
        val next = path.copy(addresses = addresses)
        if (!cold && path.addresses.isEmpty() && path == settled) {
            current = next
            settled = next
        } else {
            update(next)
        }
    }

    // Если Android не прислал смену сети, восполняем её снимком из
    // очереди службы. Не отменяем уже идущий переход старым снимком.
    fun reconcile(network: T, cellular: Boolean) {
        if (current != null && current != settled) return
        val known = (current ?: settled)?.takeIf { it.network == network }
        update(known?.copy(cellular = cellular) ?: Path(network, cellular))
    }

    // У некоторых прошивок activeNetwork указывает на сам VPN.
    // physical возвращает признак сотовой сети или null для непригодного
    // интерфейса. Порядок нескольких доступных сетей не задаёт приоритет.
    fun inspect(
        active: T?,
        refreshAddresses: Boolean,
        physical: (T) -> Boolean?,
        available: () -> List<T>,
        localAddresses: (T) -> Set<InetAddress>?,
    ) {
        val known = currentNetwork
        if (active != null && active != known) {
            val mobile = physical(active)
            if (mobile != null) {
                reconcile(active, mobile)
                return
            }
        }
        if (known != null) {
            // В обычном цикле достаточно прочитать activeNetwork. После сна
            // его идентификатор может остаться прежним даже при потере сети.
            if (active == known && !refreshAddresses) return
            val mobile = physical(known)
            if (mobile != null) {
                if (refreshAddresses) {
                    if (current == settled) reconcile(known, mobile)
                    localAddresses(known)?.let { addresses(known, it) }
                }
                return
            }
        }
        val only = available().mapNotNull { n -> physical(n)?.let { n to it } }.singleOrNull()
        if (only != null) reconcile(only.first, only.second)
        else if (known != null) lost(known)
    }

    private fun update(next: Path<T>) {
        if (current == next) return
        val ticket = ++revision
        if (current?.network != next.network) bind(next.network)
        current = next
        if (!cold && settled == null) settled = next
        if (!cold && settled == next) {
            resume()
            return
        }
        later {
            if (ticket == revision) {
                cold = false
                settled = next
                restart()
            }
        }
    }

    fun lost(previous: T) {
        if (current?.network != previous) return
        val ticket = ++revision
        current = null
        bind(null)
        later {
            if (ticket == revision) {
                // После долгой потери связи даже тот же Network может
                // уже не обслуживать старые TCP и DNS-соединения.
                cold = true
                waiting()
            }
        }
    }

    fun reset() {
        revision++
        current = null
        settled = null
        cold = false
    }
}
