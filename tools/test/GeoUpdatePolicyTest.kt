package online.pvpnass.client

import java.io.File
import java.nio.file.Files
import java.security.MessageDigest

private fun digest(bytes: ByteArray) = MessageDigest.getInstance("SHA-256").digest(bytes)
    .joinToString("") { "%02x".format(it.toInt() and 255) }

fun main() {
    val off = GeoPlan()
    check(off.days == 0 && !off.compact && off.agent == "PVPNASS/1 (android geodata)")
    check(!off.canRun(0, true, InstallPolicy.Route.XRAY, pendingSession = false))
    for (days in listOf(1, 3, 7, 30)) {
        val plan = GeoPlan(days, compact = true)
        check(plan.agent == "PVPNASS/1" && plan.interval == 86_400_000L * days)
        check(plan.canRun(days, true, InstallPolicy.Route.XRAY, pendingSession = true))
        check(plan.canRun(days, true, InstallPolicy.Route.PLATFORM, pendingSession = false))
        check(!plan.canRun(days, true, InstallPolicy.Route.PLATFORM, pendingSession = true))
        check(!plan.canRun(days, true, InstallPolicy.Route.BLOCKED, pendingSession = false))
        check(!plan.canRun(days, false, InstallPolicy.Route.XRAY, pendingSession = false))
        check(!plan.canRun(0, true, InstallPolicy.Route.XRAY, pendingSession = false))
        check(!plan.canRun(days + 1, true, InstallPolicy.Route.XRAY, pendingSession = false))
    }
    for (days in listOf(-1, 2, 4, 6, 8, 29, 31, Int.MAX_VALUE)) {
        check(runCatching { GeoPlan(days) }.isFailure)
    }
    val ip = ByteArray(91031) { it.toByte() }
    val site = ByteArray(8312) { (it + 1).toByte() }
    val tag = "20261225223848"
    val wire = "$tag|${ip.size}|${digest(ip)}|${site.size}|${digest(site)}"
    val pair = checkNotNull(GeoPair.parse(wire))
    check(pair.encode() == wire && pair.bytes == ip.size + site.size)
    check(pair.file("geoip.dat").sha == digest(ip))
    check(runCatching { pair.file("../geoip.dat") }.isFailure)
    for (bad in listOf("", "$wire|", wire.replace(tag, "../app"), wire.replace(tag,"20260231000000"),
        wire.replace(digest(ip),"0"), wire.replace("91031","25165825"), wire.replace("8312|","-1|"))) {
        check(GeoPair.parse(bad) == null)
    }

    val first = GeoHistory().select(pair)
    check(!first.accepts(pair) && first.selected == pair && first.previous == null)
    val newer = pair.copy(tag = "20261226000001")
    val second = first.select(newer)
    check(second.selected == newer && second.previous == pair)
    check(!second.accepts(pair))
    val restored = second.restore()
    check(restored.selected == pair && restored.previous == null && restored.accepts(newer))
    check(!restored.accepts(newer.copy(ip = newer.site)))
    check(restored.reset().selected == null && restored.reset().previous == null)
    check(!restored.reset().accepts(pair.copy(tag = "20261224000000")))
    for (state in listOf(GeoHistory(), first, second, restored, restored.reset())) {
        check(GeoHistory.decode(state.encode()) == state)
    }
    check(GeoHistory.decode("$wire\n../bad") == null)
    check(second.recover { it == pair }.let { it.selected == pair && it.fallback })
    check(second.recover { false }.let { it.selected == null && it.fallback })
    check(second.recover { true } == second)
    val attempts = mutableListOf<String?>()
    // Обе суммы подходят, но Xray не смог перечитать таблицы нового
    // каталога. Публиковать выбор можно только после успешной активации.
    val usable = second.open(valid = { true }) {
        attempts.add(it?.tag)
        it == pair
    }
    check(attempts == listOf(newer.tag, pair.tag) && usable.selected == pair && usable.fallback)
    attempts.clear()
    val bundled = second.open(valid = { it != newer }) {
        attempts.add(it?.tag)
        it == null
    }
    check(attempts == listOf(pair.tag, null) && bundled.selected == null && bundled.fallback)
    check(runCatching { second.open(valid = { true }, activate = { false }) }.isFailure)

    val root = Files.createTempDirectory("pvpnass-geo-test").toFile()
    val shelf = GeoShelf(root)
    var pending = ByteArray(0)
    var redirect = "https://release-assets.githubusercontent.com/asset?temporary=1"
    var fail = ""
    var alive = true
    val calls = mutableListOf<String>()
    fun download(): GeoDownload {
        calls.clear()
        return GeoDownload(open = { step, url ->
            calls.add(url)
            check(step == calls.size)
            val isIp = url.endsWith("geoip-lite.dat")
            val moved = isIp || fail == "metaRedirect" && url == GeoDownload.API
            pending = when {
                url == GeoDownload.API -> if (fail == "long") ByteArray(524289) else "metadata".toByteArray()
                moved -> ByteArray(0)
                url == redirect -> ip
                url.endsWith("geosite.dat") -> when(fail) {
                    "wrong" -> ByteArray(site.size)
                    "short" -> site.copyOf(site.size - 1)
                    "extra" -> site + byteArrayOf(1)
                    else -> site
                }
                else -> error("external network")
            }
            val headers = when {
                moved -> mapOf("location" to redirect)
                fail == "length" -> mapOf("content-length" to "429496729600")
                fail == "html" -> mapOf("content-type" to "text/html")
                else -> emptyMap()
            }
            mapOf("status" to if (moved) 302 else if (fail == "http") 429 else 200, "headers" to headers)
        }, read = { step ->
            check(step == calls.size)
            pending.take(2048).toByteArray().also {
                pending = pending.copyOfRange(it.size, pending.size)
                if (fail == "cancel") alive = false
            }
        }, active = { alive })
    }
    val base = File(root.canonicalFile, "bundled.dat")
    try {
        val expected = GeoDigest.Result(ip.size, digest(ip))
        var repairs = 0
        fun prepareBase() = verifiedGeoBase(base, expected) {
            repairs++
            base.writeBytes(ip)
        }
        prepareBase()
        prepareBase()
        check(repairs == 1)
        base.writeBytes(ByteArray(ip.size))
        check(runCatching { verifiedGeoBase(base, expected) }.isFailure)
        check(base.readBytes().contentEquals(ByteArray(ip.size)))
        check(runCatching { verifiedGeoBase(base, expected) { base.writeBytes(site) } }.isFailure)
        prepareBase()
        check(repairs == 2 && base.readBytes().contentEquals(ip))
        check(runCatching { verifiedGeoBase(base, GeoDigest.Result(0, "")) }.isFailure)
        check(download().metadata().decodeToString() == "metadata")
        for (error in listOf("metaRedirect","length","long","html","http")) {
            fail = error
            check(runCatching { download().metadata() }.isFailure)
            check(calls.size == 1)
        }
        fail = ""
        fun install(offer: GeoPair, validation: String = "ok") {
            val transfer = download()
            shelf.prepare(offer, setOf(pair.tag), { alive },
                write = { transfer.writePair(offer, it) }, verify = { validation })
        }
        install(pair)
        check(shelf.valid(pair))
        check(calls.size == 3 && calls[1] == redirect)
        check(calls.first() == "https://github.com/XTLS/Xray-rules-dat/releases/download/$tag/geoip-lite.dat")
        check(calls.last().endsWith("/$tag/geosite.dat"))
        for (error in listOf("wrong","short","extra","length","html","http","cancel")) {
            fail = error
            check(runCatching { install(newer) }.isFailure)
            check(shelf.valid(pair) && !shelf.valid(newer))
            alive = true
        }
        fail = ""
        for (reason in listOf("invalid","incompatible")) {
            check(runCatching { install(newer, reason) }.isFailure)
            check(shelf.valid(pair) && !shelf.valid(newer))
        }
        for (url in listOf("http://release-assets.githubusercontent.com/file",
            "https://example.invalid/file","https://user@release-assets.githubusercontent.com/file")) {
            redirect = url
            check(runCatching { install(newer) }.isFailure)
            check(calls.size == 1)
        }
        redirect = "https://release-assets.githubusercontent.com/asset"
        install(newer)
        check(shelf.valid(pair) && shelf.valid(newer))
        File(shelf.directory(pair),"geoip.dat").writeBytes(ByteArray(ip.size))
        check(!shelf.valid(pair) && shelf.valid(newer))
        check(runCatching { install(pair) }.isFailure)
        shelf.clean(setOf(newer.tag))
        check(!shelf.directory(pair).exists() && shelf.valid(newer))
        check(root.listFiles()!!.size == 2 && base.readBytes().contentEquals(ip))
    } finally {
        shelf.clean(emptySet())
        if (base.isFile) check(base.delete())
        check(root.delete())
    }
    println("Android GeoIP and GeoSite pair, rollback, source, digest and cancellation OK")
}
