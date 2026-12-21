package online.pvpnass.client

// Окно после запуска по ярлыку и окно после «Поделиться» могут временно
// сосуществовать. onStop предыдущего окна не должен скрывать новое.
// Коллекции используются на main, служба читает только volatile-флаг.
internal class AndroidWindows<T : Any> {
    private val active = mutableSetOf<Any>()
    private val listeners = mutableMapOf<Any, T>()

    @Volatile var visible = false
        private set

    fun start(token: Any) {
        active.add(token)
        visible = true
    }

    fun stop(token: Any) {
        active.remove(token)
        visible = active.isNotEmpty()
    }

    fun attach(token: Any, listener: T) { listeners[token] = listener }

    fun detach(token: Any) { listeners.remove(token) }

    // В фоне Flutter по-прежнему должен узнавать о завершении сеанса,
    // а секундные отсчёты и скорость нужны только видимым окнам.
    fun targets(phaseChanged: Boolean): List<T> =
        if (phaseChanged) listeners.values.toList()
        else active.mapNotNull { listeners[it] }
}
