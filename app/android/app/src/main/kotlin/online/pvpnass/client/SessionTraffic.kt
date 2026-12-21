package online.pvpnass.client

// На каждой смене физической сети Xray может заново начать счёт с нуля.
// Первый блок нового ядра иногда больше последнего показания старого.
// Поэтому граница явная, а не угадывается по уменьшению числа байтов.
internal class SessionTraffic {
    private var priorSent = 0L
    private var priorReceived = 0L
    private var currentSent = 0L
    private var currentReceived = 0L

    val sent get() = priorSent + currentSent
    val received get() = priorReceived + currentReceived

    fun record(up: Long?, down: Long?) {
        if (up != null && up > currentSent) currentSent = up
        if (down != null && down > currentReceived) currentReceived = down
    }

    fun finishCore(up: Long?, down: Long?) {
        record(up, down)
        priorSent += currentSent
        priorReceived += currentReceived
        currentSent = 0
        currentReceived = 0
    }
}
