package online.pvpnass.client

internal data class ReserveProof(val id: Long, val source: Long, val target: Long,
    val session: Long, val epoch: Long, val revision: Long)

internal data class ReserveCheckRequest(val key: ReserveProof, val service: String, val timeout: Int) {
    val second get() = if (service == "cloudflare") "google" else "cloudflare"

    companion object {
        fun parse(arguments: Any?): ReserveCheckRequest? {
            val data = arguments as? Map<*, *> ?: return null
            fun number(name: String): Long = when (val value = data[name]) {
                is Long -> value
                is Int -> value.toLong()
                else -> -1
            }
            if (data.size != 9 || data["confirmed"] != true) return null
            val key = ReserveProof(number("id"), number("source"), number("target"),
                number("session"), number("epoch"), number("revision"))
            val timeout = number("timeout")
            val service = data["service"] as? String ?: return null
            if (key.id <= 0 || key.source <= 0 || key.target <= 0 || key.target == key.source ||
                key.session <= 0 || key.epoch < 0 || key.revision < 0 || timeout !in 1..20 ||
                service !in setOf("google", "cloudflare", "apple")) return null
            return ReserveCheckRequest(key, service, timeout.toInt())
        }
    }
}

internal data class ReserveFrame(val node: Long, val session: Long, val epoch: Long,
    val revision: Long, val route: Long, val conditions: Long, val network: Any,
    val sent: Long, val received: Long) {
    fun matches(key: ReserveProof) = node == key.source && session == key.session &&
        epoch == key.epoch && revision == key.revision && sent >= 0 && received >= 0
}

internal enum class CheckStage { WAIT, PROBE, VERIFIED, USED, REPLY, NO_TRAFFIC, UNKNOWN, CANCELLED }

// Сначала наблюдаем реальные счётчики входа, не вызывая проверок Xray.
// Нужны две раздельные отправки без ответа. Успех любого сайта, иной выход
// или появление входящих байтов исключают выдачу разрешения на переход.
internal class ReserveTrial(
    val request: ReserveCheckRequest,
    val initial: ReserveFrame,
    private val started: Long,
) {
    private var stage = CheckStage.WAIT
    private var latest = started
    private var sent = initial.sent
    private var firstAt: Long? = null
    private var attempts = 0
    private var output = 0L
    private var approvedAt = 0L
    val verified get() = stage == CheckStage.VERIFIED
    val service get() = if (output == 0L) request.service else request.second

    private fun set(next: CheckStage): CheckStage {
        stage = next
        return next
    }

    fun observe(frame: ReserveFrame?, now: Long): CheckStage {
        if (stage != CheckStage.WAIT && stage != CheckStage.PROBE && !verified) return stage
        if (frame == null || !frame.matches(request.key) || frame.network != initial.network ||
            frame.route != initial.route || frame.conditions != initial.conditions ||
            frame.sent < sent || frame.received < initial.received || now < latest ||
            now - started > 20_000L + request.timeout * 2_000L ||
            verified && now - approvedAt > 5_000L) return set(CheckStage.CANCELLED)
        if (frame.received > initial.received) return set(CheckStage.REPLY)
        latest = now
        if (stage == CheckStage.WAIT) {
            if (frame.sent > sent) {
                if (firstAt == null) firstAt = now
                attempts++
            }
            if (now - started <= 12_000 && attempts >= 2 && now - checkNotNull(firstAt) >= 8_000) {
                stage = CheckStage.PROBE
            } else if (now - started >= 12_000) return set(CheckStage.NO_TRAFFIC)
        }
        sent = frame.sent
        return stage
    }

    fun result(frame: ReserveFrame?, now: Long, ms: Long, failedRoute: Long): CheckStage {
        if (stage != CheckStage.PROBE) return set(CheckStage.CANCELLED)
        if (observe(frame, now) != CheckStage.PROBE) return stage
        if (ms > 0) return set(CheckStage.REPLY)
        // -4/-8 сами по себе не доказывают отказ транспорта. В Go отдельно
        // проверены тип ошибки, выбор прокси и отсутствие установленного TLS.
        if ((ms != -4L && ms != -8L) || failedRoute <= 0) return set(CheckStage.UNKNOWN)
        if (output == 0L) {
            output = failedRoute
            return stage
        }
        if (output != failedRoute) return set(CheckStage.UNKNOWN)
        approvedAt = now
        return set(CheckStage.VERIFIED)
    }

    fun claim(key: ReserveProof, frame: ReserveFrame?, now: Long): Boolean {
        val valid = request.key == key && verified && observe(frame, now) == CheckStage.VERIFIED
        set(CheckStage.USED)
        return valid
    }
}
