package online.pvpnass.client

import java.net.URI

internal object InstallPolicy {
    private val knownInteractive = setOf("xiaomi", "redmi", "poco")
    private val savedState = Regex("(?:v2:)?[a-f0-9]{64}")
    fun fingerprint(value: String) = savedState.matches(value)

    fun preferFileInstaller(manufacturer: String, brand: String, sdk: Int, canOpenSession: Boolean): Boolean =
        sdk < 31 || !canOpenSession || manufacturer.trim().lowercase() in knownInteractive ||
            brand.trim().lowercase() in knownInteractive

    // Резервный путь доступен на любой марке и только один раз.
    fun offerSystemInstaller(verified: Boolean, prompted: Boolean, external: Boolean): Boolean =
        verified && !prompted && !external

    // Возврат из установщика не разрешает запуск. Предложить пользователю
    // восстановление можно, только если исчез именно подтверждённый сеанс.
    fun offerReconnect(active: Boolean, manual: Boolean, idle: Boolean,
                       epoch: Long, sequence: Long, state: Map<String, Any?>): Boolean =
        active && !manual && idle && epoch >= 0 && sequence > 0 &&
            state["phase"] == "disconnected" && state["error"] == null &&
            state["stopEpoch"] == epoch && state["sessionSeq"] == sequence

    // Собственный пакет исключён из TUN для защиты от петли. Пока служба
    // ещё запускается или останавливается, прямой запрос не разрешаем.
    enum class Route { XRAY, PLATFORM, BLOCKED }
    fun route(phase: Any?, error: Any? = null, idle: Boolean = false) = when (phase) {
        "connected" -> Route.XRAY
        "disconnected" -> if (idle && error == null) Route.PLATFORM else Route.BLOCKED
        // Отказ в разрешении до запуска службы. Ошибка очистки, потеря
        // сети и неизвестный статус не доказывают, что туннеля уже нет.
        "error" -> if (error == "permissionDenied" && idle) Route.PLATFORM else Route.BLOCKED
        else -> Route.BLOCKED
    }

    private const val REPO = "asseriess000-sys/PVPNASS"
    private const val GEO_REPO = "XTLS/Xray-rules-dat"
    private val dataFile = Regex("""/$GEO_REPO/releases/download/[0-9]{14}/(?:geoip-lite|geosite)\.dat""")
    private val page = Regex("""per_page=100&page=[1-9][0-9]{0,5}""")
    private val asset = Regex("""/$REPO/releases/download/([^/]+)/PVPNASS-([^/]+)-android-(?:arm64-v8a|armeabi-v7a|x86_64|universal)\.apk""")

    private fun apk(path: String): Boolean {
        val parts = asset.matchEntire(path)?.groupValues ?: return false
        return ReleaseVersion.androidTag(parts[1])?.name == parts[2]
    }

    fun endpoint(page: Int) = "https://api.github.com/repos/$REPO/releases?per_page=100&page=$page"

    fun permits(address: String, geo: Boolean = false, redirect: Boolean = false): Boolean {
        if (address.length !in 1..16384 || address.any { it <= ' ' || it == '\\' || it == '#' }) return false
        val uri = runCatching { URI(address) }.getOrNull() ?: return false
        if (uri.scheme != "https" || uri.rawUserInfo != null || uri.port !in setOf(-1, 443) ||
            uri.rawAuthority !in setOf(uri.host, "${uri.host}:443") || uri.rawPath.isNullOrEmpty()) return false
        if (geo) return when (uri.host) {
            "api.github.com" -> uri.rawPath == "/repos/$GEO_REPO/releases/latest" && uri.rawQuery == null
            "github.com" -> uri.rawQuery == null && dataFile.matches(uri.rawPath)
            "release-assets.githubusercontent.com" -> redirect
            else -> false
        }
        return when (uri.host) {
            "api.github.com" -> uri.rawPath == "/repos/$REPO/releases" && page.matches(uri.rawQuery ?: "")
            "github.com" -> uri.rawQuery == null && apk(uri.rawPath)
            "release-assets.githubusercontent.com", "objects.githubusercontent.com" -> redirect
            else -> false
        }
    }

    // На Android 9+ PackageManager возвращает уже проверенную цепочку
    // ротации от старого к новому ключу. Общего далёкого предка недостаточно.
    fun <T> signersCompatible(installed: Set<T>, next: Set<T>, history: List<T>): Boolean {
        if (installed.isEmpty() || next.isEmpty()) return false
        if (installed == next) return true
        return installed.size == 1 && next.size == 1 && history.size >= 2 &&
            history.last() == next.single() && installed.single() in history.dropLast(1)
    }

    fun problem(installed: String, next: String, code: Long, newCode: Long,
                sdk: Int, minimum: Int, abi: Boolean, available: Long,
                apkBytes: Long, nativeBytes: Long): String? = when {
        installed != next -> "package"
        newCode <= code -> "version"
        minimum !in 1..sdk -> "sdk"
        !abi -> "abi"
        apkBytes !in 1L..134217728L || nativeBytes !in 0L..1073741824L -> "archive"
        available < apkBytes + nativeBytes + 16 * 1024 * 1024 -> "space"
        else -> null
    }
}

// Один экземпляр на попытку установки. Android может вернуть результат
// даже после истечения тайм-аута, когда на том же окне уже открыт повтор.
internal class ReleasePrompt(private val owner: Any) {
    enum class Step { ACCESS, INSTALL }
    private var code: Int? = null
    private var step: Step? = null

    fun begin(value: Step): Int {
        val next = nextCode()
        code = next
        step = value
        return next
    }

    fun take(activity: Any, resultCode: Int): Step? {
        if (owner !== activity || code != resultCode) return null
        val value = step
        cancel()
        return value
    }

    fun cancel() {
        code = null
        step = null
    }

    companion object {
        // Диалоги документов начинаются с 0x3900, разрешения VPN с 0x5100.
        // Старый результат не получает второго шанса даже после исчерпания
        // диапазона в одном процессе. Новую установку тогда не открываем.
        private var next = 0x2100
        @Synchronized
        private fun nextCode(): Int {
            check(next < 0x3900)
            return next++
        }
    }
}
