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

// Все вызовы, включая отложенные, выполняются на одном потоке службы.
// Устаревший таймер не должен перезапускать ядро следующего сеанса.
internal class NetworkHandover<T : Any>(
    private val later: (() -> Unit) -> Unit,
    private val bind: (T?) -> Unit,
    private val waiting: () -> Unit,
    private val resume: () -> Unit,
    private val restart: () -> Unit,
) {
    private var current: T? = null
    private var settled: T? = null
    private var revision = 0L

    fun available(next: T) {
        if (current == next) return
        val ticket = ++revision
        current = next
        bind(next)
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
        if (current != previous) return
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
