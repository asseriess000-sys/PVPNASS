package online.pvpnass.client

/** Только для нового TUN. Узнаём один признак транспорта без имён,
 * адресов, UID, списка программ или записи сетей в журнал. */
internal object VpnAdmissionPolicy {
    fun <T : Any> canStart(
        active: () -> T?,
        visible: () -> List<T>,
        vpn: (T) -> Boolean?,
    ): Boolean = try {
        val first = active()
        if (first != null && vpn(first) != false) false
        else if (visible().any { vpn(it) != false }) false
        else active()?.let { vpn(it) == false } ?: true
    } catch (_: RuntimeException) {
        false
    }
}
