package online.pvpnass.client

import android.content.Context
import android.util.AtomicFile
import bridge.Bridge
import java.io.File

// Каталоги одной версии неизменяемы. Смена выбора не заменяет файлы
// работающей службы и не вызывает Bridge.setAssets() из потока загрузки.
internal object GeoRuntime {
    private var baseDigests: Map<String, GeoDigest.Result>? = null
    private var loaded = false
    private var live: GeoPair? = null
    private val verified = mutableSetOf<GeoPair>()
    // Активные замеры используют отдельный процесс :probe. Уже выданные
    // ему каталоги не удаляем до следующего запуска основного процесса.
    private val issued = mutableSetOf<String>()

    data class Copy(val directory: File, val release: GeoPair?, val ready: Boolean)

    private fun root(c: Context, name: String): File {
        val parent = c.noBackupFilesDir.canonicalFile
        val path = File(parent, name)
        ensureGeo(path.canonicalFile == path, "storage")
        return path
    }

    private fun shelf(c: Context) = GeoShelf(root(c, "geo-versions"))
    private fun pointer(c: Context) = AtomicFile(root(c, "geo-choice"))

    private fun read(c: Context): GeoHistory = try {
        pointer(c).openRead().use {
            ensureGeo(it.channel.size() in 1L..1024L, "storage")
            GeoHistory.decode(it.readBytes().toString(Charsets.US_ASCII))
                ?: GeoHistory(fallback = true)
        }
    } catch (_: java.io.FileNotFoundException) {
        GeoHistory(fallback = pointer(c).baseFile.exists())
    } catch (_: Exception) {
        GeoHistory(fallback = true)
    }

    private fun save(c: Context, choice: GeoHistory) {
        val file = pointer(c)
        val stream = file.startWrite()
        try {
            stream.write(choice.encode().toByteArray(Charsets.US_ASCII))
            file.finishWrite(stream)
        } catch (e: Exception) {
            file.failWrite(stream)
            throw e
        }
        ensureGeo(read(c) == choice, "storage")
    }

    @Suppress("DEPRECATION")
    private fun revision(c: Context) = c.packageManager.getPackageInfo(c.packageName, 0).lastUpdateTime

    // При обновлении APK используем встроенный комплект как новый эталон.
    // Представление состояния файлов само эту подготовку не запускает.
    @Synchronized
    private fun bundle(c: Context): File {
        val dir = root(c, "geo")
        if (baseDigests != null) return dir
        ensureGeo(dir.isDirectory || dir.mkdirs(), "storage")
        val prefs = LastSession.prefs(c)
        val revision = revision(c)
        val refresh = prefs.getLong("geo.updated", -1) != revision
        baseDigests = GeoShelf.files.associateWith { name ->
            val file = File(dir, name)
            val apk = c.assets.open(name).use { GeoDigest.read(it, { true }) {} } ?: throw GeoProblem("invalid")
            verifiedGeoBase(file, apk) {
                val dest = AtomicFile(file)
                val out = dest.startWrite()
                try {
                    c.assets.open(name).use { it.copyTo(out) }
                    dest.finishWrite(out)
                } catch (e: Exception) {
                    dest.failWrite(out)
                    throw e
                }
            }
            apk
        }
        if (refresh) prefs.edit().putLong("geo.updated", revision).apply()
        return dir
    }

    private fun verifyBase(base: File) {
        for ((name, hash) in checkNotNull(baseDigests)) verifiedGeoBase(File(base, name), hash)
    }

    // Сравнение категорий делаем с подписанным APK. Повреждение старой
    // рабочей копии не должно ослабить эту проверку.
    private fun compare(c: Context, candidate: File): String {
        val base = bundle(c)
        verifyBase(base)
        return Bridge.verifyGeoPair(base.path, candidate.path)
    }

    private fun valid(c: Context, pair: GeoPair): Boolean = runCatching {
        val files = shelf(c)
        if (!files.valid(pair)) return false
        if (pair !in verified) {
            if (compare(c, files.directory(pair)) != "ok") return false
            verified.add(pair)
        }
        true
    }.getOrDefault(false)

    // Выбор выполняется в очереди открытия сеанса. Пока служба активна,
    // проверка сервера и проверка нового профиля остаются на той же паре.
    @Synchronized
    fun assets(c: Context, starting: Boolean): String? {
        val hadBase = baseDigests != null
        val base = bundle(c)
        if (loaded && (VpnState.background != null || VpnState.active && !starting)) return live?.tag
        val prior = read(c)
        if (loaded && !starting && prior.selected == live) return live?.tag
        // Если Xray не смог перечитать один из двух реестров, прежний
        // комплект проходит такую же проверку. Публикуем только готовую пару.
        val choice = prior.open(valid = { valid(c, it) }) { pair ->
            runCatching {
                if (hadBase && pair == null && (starting || !loaded || live != null)) verifyBase(base)
                if (!loaded || live != pair) {
                    val dir = if (pair == null) base else shelf(c).directory(pair)
                    loaded = false
                    Bridge.setAssets(dir.path)
                    if (pair != null) issued.add(pair.tag)
                    live = pair
                    loaded = true
                }
                true
            }.getOrDefault(false)
        }
        if (choice != prior) save(c, choice)
        return choice.selected?.tag
    }

    // В Binder попадает только проверенный тег из основного процесса.
    // Передавать путь в составе измеряемого JSON не нужно.
    fun probeDirectory(c: Context, tag: String?): File {
        if (tag == null) return root(c, "geo")
        require(Regex("[0-9]{14}").matches(tag))
        val dir = File(root(c, "geo-versions"), tag)
        ensureGeo(dir.canonicalFile == dir && dir.isDirectory, "storage")
        return dir
    }

    @Synchronized
    fun copy(c: Context): Copy {
        val pair = if (loaded && VpnState.active) live else read(c).selected
        return if (pair != null) {
            issued.add(pair.tag)
            Copy(shelf(c).directory(pair), pair, true)
        } else Copy(root(c, "geo"), null, baseDigests != null ||
            LastSession.prefs(c).getLong("geo.updated", -1) == revision(c))
    }

    @Synchronized
    fun status(c: Context, offer: GeoPair? = null): Map<String, Any?> {
        val choice = read(c)
        return mapOf(
            "selected" to choice.selected?.tag,
            "previous" to choice.previous?.tag,
            "pending" to (loaded && VpnState.active && live != choice.selected),
            "fallback" to choice.fallback,
            "tag" to offer?.tag,
            "bytes" to offer?.bytes,
            "available" to (offer != null && choice.accepts(offer)),
        )
    }

    fun install(c: Context, offer: GeoPair, transfer: GeoDownload,
                active: () -> Boolean, commit: () -> Unit) {
        val shelf = shelf(c)
        val before: GeoHistory
        val keep: Set<String>
        synchronized(this) {
            before = read(c)
            ensureGeo(before.accepts(offer), "stale")
            keep = issued + listOfNotNull(before.selected?.tag, before.previous?.tag)
            shelf.clean(keep)
        }
        // Сеть и проверка многомегабайтных файлов не блокируют очередь VPN.
        shelf.prepare(offer, keep, active,
            write = { transfer.writePair(offer, it) }, verify = { compare(c, it) })
        synchronized(this) {
            ensureGeo(before == read(c), "stale")
            commit()
            save(c, before.select(offer))
            verified.add(offer)
        }
    }

    @Synchronized
    fun restore(c: Context, expected: String, reset: Boolean, commit: () -> Unit) {
        val before = read(c)
        ensureGeo(before.selected?.tag == expected, "stale")
        val after = if (reset) before.reset() else before.restore()
        if (after.selected == null) verifyBase(bundle(c))
        else ensureGeo(valid(c, after.selected), "invalid")
        commit()
        save(c, after)
    }
}
