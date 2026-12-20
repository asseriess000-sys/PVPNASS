package online.pvpnass.client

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

// Во время короткого подбора мобильного выхода не ждём очередного
// обновления уведомления. При погашенном экране экономим батарею.
internal fun sampleInterval(visible: Boolean, interactive: Boolean, speed: Boolean,
    selecting: Boolean = false, watching: Boolean = false): Long = when {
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

// Все вызовы, включая отложенные, выполняются на одном потоке службы.
// Устаревший таймер не должен перезапускать ядро следующего сеанса.
internal class NetworkHandover<T : Any>(
    private val later: (() -> Unit) -> Unit,
    private val bind: (T?) -> Unit,
    private val waiting: () -> Unit,
    private val resume: () -> Unit,
    private val restart: () -> Unit,
) {
    private data class Path<T>(val network: T, val cellular: Boolean)
    private var current: Path<T>? = null
    private var settled: Path<T>? = null
    val cellular get() = settled?.cellular == true
    val network get() = settled?.network
    val currentNetwork get() = current?.network
    val ready get() = current != null && current == settled
    private var cold = false
    private var revision = 0L

    // Снимок перед первым запуском, включая восстановление из плитки.
    fun start(network: T, cellular: Boolean) {
        revision++
        cold = false
        current = Path(network, cellular)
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
        update(Path(network, cellular))
    }

    fun capabilities(network: T, cellular: Boolean) {
        if (current?.network == network) update(Path(network, cellular))
    }

    // Если Android не прислал смену сети, восполняем её снимком из
    // очереди службы. Не отменяем уже идущий переход старым снимком.
    fun reconcile(network: T, cellular: Boolean) {
        if (current != null && current != settled) return
        update(Path(network, cellular))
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
        later { if (ticket == revision) waiting() }
    }

    fun reset() {
        revision++
        current = null
        settled = null
        cold = false
    }
}
