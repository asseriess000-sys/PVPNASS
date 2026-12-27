package online.pvpnass.client

import java.io.ByteArrayOutputStream
import java.io.File
import java.io.OutputStream
import java.net.URI
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.TimeZone

internal class GeoProblem(val code: String) : Exception()

internal fun ensureGeo(allowed: Boolean, code: String) {
    if (!allowed) throw GeoProblem(code)
}

// Настройки живут только на телефоне. Произвольный заголовок, интервал
// или флаг из подписки и профиля никогда не попадает в сетевой запрос.
internal data class GeoPlan(val days: Int = 0, val compact: Boolean = false) {
    init { require(days in choices) }
    val interval get() = 86_400_000L * days
    val agent get() = if (compact) "PVPNASS/1" else "PVPNASS/1 (android geodata)"

    fun canRun(expected: Int, unmetered: Boolean, route: InstallPolicy.Route, pendingSession: Boolean) =
        days > 0 && days == expected && unmetered && when (route) {
            InstallPolicy.Route.XRAY -> true
            InstallPolicy.Route.PLATFORM -> !pendingSession
            InstallPolicy.Route.BLOCKED -> false
        }

    companion object {
        val choices = setOf(0, 1, 3, 7, 30)
    }
}

private val geoSha = Regex("[a-f0-9]{64}")
private val geoTag = Regex("[0-9]{14}")

// Восстанавливать разрешено только при первом открытии копии, до её выдачи
// ядру. При сравнении обновления или повторном запуске работаем только на чтение.
internal fun verifiedGeoBase(file: File, expected: GeoDigest.Result, repair: (() -> Unit)? = null) {
    ensureGeo(expected.bytes in 1..GeoDigest.maxBytes && geoSha.matches(expected.sha), "invalid")
    ensureGeo(file.canonicalFile == file.absoluteFile && (!file.exists() || file.isFile), "storage")
    fun matches() = file.isFile && file.length() == expected.bytes.toLong() &&
        file.inputStream().use { GeoDigest.read(it, { true }) {} } == expected
    if (matches()) return
    if (repair == null) throw GeoProblem("invalid")
    repair()
    ensureGeo(matches(), "storage")
}

internal data class GeoEntry(val bytes: Int, val sha: String) {
    init { require(bytes in 1..24 * 1024 * 1024 && geoSha.matches(sha)) }
}

internal data class GeoPair(val tag: String, val ip: GeoEntry, val site: GeoEntry) {
    init {
        require(geoTag.matches(tag) && tag >= "20261109000000")
        val format = SimpleDateFormat("yyyyMMddHHmmss", Locale.ROOT).apply {
            timeZone = TimeZone.getTimeZone("UTC")
            isLenient = false
        }
        require(format.parse(tag) != null)
    }

    val bytes get() = ip.bytes + site.bytes
    fun file(name: String): GeoEntry = when (name) {
        "geoip.dat" -> ip
        "geosite.dat" -> site
        else -> throw GeoProblem("invalid")
    }

    fun encode() = "$tag|${ip.bytes}|${ip.sha}|${site.bytes}|${site.sha}"

    companion object {
        fun parse(wire: String): GeoPair? = runCatching {
            require(wire.length <= 180)
            val parts = wire.split('|')
            require(parts.size == 5)
            GeoPair(parts[0], GeoEntry(parts[1].toInt(), parts[2]), GeoEntry(parts[3].toInt(), parts[4]))
                .also { require(it.encode() == wire) }
        }.getOrNull()
    }
}

// Смена активной версии публикуется одной короткой записью. После ручного
// отката помним последнюю принятую пару и не разрешаем её тихую подмену.
internal data class GeoHistory(
    val selected: GeoPair? = null,
    val previous: GeoPair? = null,
    private val newest: GeoPair? = null,
    val fallback: Boolean = false,
) {
    fun accepts(pair: GeoPair) = selected != pair &&
        (newest == null || pair == newest || pair.tag > newest.tag)

    fun select(pair: GeoPair): GeoHistory {
        ensureGeo(accepts(pair), "stale")
        return GeoHistory(pair, selected, pair)
    }

    fun restore() = GeoHistory(previous, newest = newest)
    fun reset() = GeoHistory(newest = newest)

    fun recover(valid: (GeoPair) -> Boolean): GeoHistory {
        if (selected == null || valid(selected)) return this
        return GeoHistory(previous?.takeIf(valid), newest = newest, fallback = true)
    }

    fun open(valid: (GeoPair) -> Boolean, activate: (GeoPair?) -> Boolean): GeoHistory {
        val choice = recover { valid(it) && activate(it) }
        if (choice.selected == null) ensureGeo(activate(null), "invalid")
        return choice
    }

    fun encode() = listOf("geo1", selected?.encode() ?: "-", previous?.encode() ?: "-",
        newest?.encode() ?: "-", if (fallback) "1" else "0").joinToString("\n")

    companion object {
        fun decode(raw: String): GeoHistory? = runCatching {
            val parts = raw.split('\n')
            require(parts.size == 5 && parts.first() == "geo1")
            fun value(index: Int) = if (parts[index] == "-") null else checkNotNull(GeoPair.parse(parts[index]))
            val history = GeoHistory(value(1), value(2), value(3), parts[4] == "1")
            require(history.encode() == raw)
            if (history.previous != null) require(history.previous.tag < checkNotNull(history.selected).tag)
            if (history.selected != null) require(history.selected == history.newest ||
                history.selected.tag < checkNotNull(history.newest).tag)
            history
        }.getOrNull()
    }
}

// Загрузчик принимает только опубликованный тег. Адреса и имена двух
// локальных файлов определяет код. Данные не распаковываются и не исполняются.
internal class GeoDownload(
    private val open: (Int, String) -> Map<String, Any>,
    private val read: (Int) -> ByteArray,
    private val active: () -> Boolean,
) {
    private var step = 0

    fun metadata(): ByteArray {
        val bytes = ByteArrayOutputStream()
        receive(API, bytes, 512 * 1024, metadata = true)
        return bytes.toByteArray()
    }

    fun writePair(pair: GeoPair, target: File) {
        for ((file, remote) in listOf("geoip.dat" to "geoip-lite.dat", "geosite.dat" to "geosite.dat")) {
            val destination = File(target, file)
            ensureGeo(destination.createNewFile(), "storage")
            destination.outputStream().use { out ->
                receive("$SOURCE/${pair.tag}/$remote", out, pair.file(file).bytes, metadata = false)
                out.fd.sync()
            }
        }
    }

    private fun receive(address: String, sink: OutputStream, limit: Int, metadata: Boolean) {
        var url = address
        var redirects = 0
        while (true) {
            ensureGeo(active(), "cancel")
            ensureGeo(++step <= 8 && InstallPolicy.permits(url, geo = true, redirect = redirects > 0), "invalid")
            val reply = open(step, url)
            val headers = reply["headers"] as? Map<*, *> ?: throw GeoProblem("invalid")
            val status = reply["status"] as? Int ?: throw GeoProblem("invalid")
            if (status in setOf(301, 302, 303, 307, 308)) {
                ensureGeo(!metadata && ++redirects <= 2, "invalid")
                val location = headers["location"] as? String ?: throw GeoProblem("invalid")
                ensureGeo(location.length in 1..16384, "invalid")
                val next = URI(url).resolve(location)
                ensureGeo(next.host == "release-assets.githubusercontent.com", "invalid")
                url = next.toString()
                continue
            }
            ensureGeo(status == 200, "network")
            val mime = (headers["content-type"] as? String)?.substringBefore(';')?.trim()
            ensureGeo(!mime.equals("text/html", ignoreCase = true), "invalid")
            val expected = (headers["content-length"] as? String)?.let {
                it.toIntOrNull() ?: throw GeoProblem("invalid")
            }
            ensureGeo(expected == null || expected in 1..limit && (metadata || expected == limit), "invalid")
            var total = 0
            while (true) {
                ensureGeo(active(), "cancel")
                val block = read(step)
                ensureGeo(active(), "cancel")
                if (block.isEmpty()) break
                ensureGeo(block.size <= limit - total, "invalid")
                sink.write(block)
                total += block.size
            }
            ensureGeo(total > 0 && (expected == null || total == expected) && (metadata || total == limit), "invalid")
            return
        }
    }

    companion object {
        const val API = "https://api.github.com/repos/XTLS/Xray-rules-dat/releases/latest"
        private const val SOURCE = "https://github.com/XTLS/Xray-rules-dat/releases/download"
    }
}

// У каждой пары свой неизменяемый каталог. Сбой на втором файле, ошибка
// SHA-256, отмена и несовместимость сразу оставляют старую пару на месте.
internal class GeoShelf(private val root: File) {
    private fun child(parent: File, name: String): File {
        val path = File(parent, name)
        ensureGeo(path.canonicalFile == File(parent.canonicalFile, name), "storage")
        return path
    }

    fun directory(pair: GeoPair): File = child(root, pair.tag)

    fun valid(pair: GeoPair): Boolean = runCatching { valid(directory(pair), pair) { true } }.getOrDefault(false)

    private fun valid(dir: File, pair: GeoPair, active: () -> Boolean): Boolean {
        for (name in files) {
            val file = child(dir, name)
            val expected = pair.file(name)
            if (!file.isFile || file.length() != expected.bytes.toLong()) return false
            val read = file.inputStream().use { GeoDigest.read(it, active) {} } ?: throw GeoProblem("cancel")
            if (read.bytes != expected.bytes || read.sha != expected.sha) return false
        }
        return true
    }

    fun prepare(pair: GeoPair, keep: Set<String>, active: () -> Boolean,
                write: (File) -> Unit, verify: (File) -> String) {
        ensureGeo(root.isDirectory || root.mkdirs(), "storage")
        val stage = child(root, "incoming")
        if (stage.exists()) remove(stage)
        ensureGeo(root.usableSpace > pair.bytes + 8L * 1024 * 1024, "storage")
        ensureGeo(stage.mkdir(), "storage")
        try {
            write(stage)
            ensureGeo(active(), "cancel")
            ensureGeo(valid(stage, pair, active), "invalid")
            when (verify(stage)) {
                "ok" -> Unit
                "incompatible" -> throw GeoProblem("incompatible")
                else -> throw GeoProblem("invalid")
            }
            ensureGeo(active(), "cancel")
            val ready = directory(pair)
            if (ready.exists()) {
                if (valid(pair)) return
                ensureGeo(pair.tag !in keep, "storage")
                remove(ready)
            }
            ensureGeo(stage.renameTo(ready), "storage")
        } finally {
            if (stage.exists()) runCatching { remove(stage) }
        }
    }

    // Удаляем только собственные известные имена внутри приватного каталога.
    // Никогда не обходим вложенные каталоги и не следуем по ссылкам.
    fun clean(keep: Set<String>) {
        for (name in root.list().orEmpty()) {
            if ((name == "incoming" || geoTag.matches(name)) && name !in keep) {
                runCatching { remove(child(root, name)) }
            }
        }
    }

    private fun remove(dir: File) {
        ensureGeo(dir.isDirectory, "storage")
        for (name in files) {
            val file = child(dir, name)
            if (file.exists()) ensureGeo(file.isFile && file.delete(), "storage")
        }
        ensureGeo(dir.delete(), "storage")
    }

    companion object {
        val files = listOf("geoip.dat", "geosite.dat")
    }
}
