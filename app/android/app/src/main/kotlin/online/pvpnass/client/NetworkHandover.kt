package online.pvpnass.client

// Смена сети перезапускает ядро, но не завершает сеанс Android.
internal fun sessionSeconds(start: Long, now: Long) = (now - start).coerceAtLeast(0L) / 1000L

// Увеличивать только при несовместимых изменениях правил сборки профиля.
internal const val PROFILE_REVISION = 1
internal fun canRestoreProfile(node: Long, revision: Int) =
    node >= 0 && revision == PROFILE_REVISION

internal fun sampleInterval(visible: Boolean, interactive: Boolean, speed: Boolean): Long = when {
    !interactive -> 15L
    visible -> 1L
    speed -> 5L
    else -> 15L
}

// Тариф и признак VALIDATED не определяют тип сети. У VPN и Wi-Fi
// может быть несколько транспортов сразу, поэтому не угадываем их тип.
internal fun isCellularPath(cellular: Boolean, wifi: Boolean, vpn: Boolean) =
    cellular && !wifi && !vpn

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
    private var revision = 0L

    // Снимок перед первым запуском, включая восстановление из плитки.
    fun start(network: T, cellular: Boolean) {
        revision++
        current = Path(network, cellular)
        settled = current
        bind(network)
    }

    fun available(network: T) {
        if (current?.network == network) return
        update(Path(network, cellular))
    }

    fun capabilities(network: T, cellular: Boolean) {
        if (current?.network == network) update(Path(network, cellular))
    }

    private fun update(next: Path<T>) {
        if (current == next) return
        val ticket = ++revision
        if (current?.network != next.network) bind(next.network)
        current = next
        if (settled == null) settled = next
        if (settled == next) {
            resume()
            return
        }
        later {
            if (ticket == revision) {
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
    }
}
