package online.pvpnass.client

// Коды системных диалогов могут вернуться после остановки, смены сервера
// или пересоздания окна. Ответ относится только к своему запросу и шагу.
internal class PermissionRequest {
    enum class Step { VPN, NOTIFICATIONS }
    private var code: Int? = null
    private var step: Step? = null

    fun begin(value: Step): Int {
        val next = nextCode()
        code = next
        step = value
        return next
    }

    fun cancel() {
        code = null
        step = null
    }

    fun finish(value: Step, result: Int): Boolean {
        if (result != code || value != step) return false
        cancel()
        return true
    }

    companion object {
        private var next = 0x5100
        @Synchronized
        private fun nextCode(): Int {
            if (next >= 0x7f00) next = 0x5100
            return next++
        }
    }
}
