package online.pvpnass.client

import java.io.ByteArrayOutputStream
import java.util.zip.GZIPOutputStream

fun main() {
    val rules = StickerSharePolicy
    val own = "online.pvpnass.client"
    val link = "https://t.me/addstickers/Test_123"
    val slot = StickerSlot()
    val first = slot.clear()
    val payload = mapOf("mime" to "text/plain", "url" to link)
    check(slot.take() == null)
    check(slot.offer(first, payload))
    check(slot.take() === payload && slot.take() == null)
    check(!slot.offer(first, payload))
    repeat(1000) {
        val obsolete = slot.clear()
        val current = slot.clear()
        check(slot.offer(current, payload))
        check(!slot.offer(obsolete, emptyMap()))
        check(slot.take() === payload)
        val delayed = slot.clear()
        slot.clear() // onStop / истечение времени
        check(!slot.offer(delayed, payload) && slot.take() == null)
    }
    check(rules.link(link) == link)
    check(rules.link(" t.me/addstickers/Test_123/ ") == link)
    for (action in listOf("addstickers", "addemoji")) {
        val canonical = "https://t.me/$action/Test_123"
        check(rules.link("https://telegram.me/$action/Test_123") == canonical)
        check(rules.link(" T.ME/${action.uppercase()}/Test_123/ ") == canonical)
        check(rules.link("tg://$action?set=Test_123") == canonical)
        check(rules.link("tg://$action?set=Test_123&extra=1") == null)
    }
    for (bad in listOf(
        null, "", "plain text", "Test_123", "open $link", "$link\n$link",
        "tg://open?set=Test_123", "https://telegram.me@other/addemoji/pack",
        "https://telegram.me/addemoji/пак", "https://t.me/addemoji/%31",
        "$link?src=other", "$link#anything", "$link/next",
        "https://t.me.example.com/addstickers/name",
        "https://t.me@example.org/addstickers/name",
        "https://t.me/addstickers/%2e%2e",
        "pvpnass://connect_without_ui", "http://t.me/addstickers/no",
        "t.me/addstickers/" + "q".repeat(65)
    )) check(rules.link(bad) == null)
    check(rules.provider("content://foreign.provider/shared/1", own) == "foreign.provider")
    for (bad in listOf(
        "file:///data/local/share", "http://foreign.provider/path",
        "content://$own/path", "content://$own.files/path",
        "content://$own%2efiles/path", "content://0@foreign.provider/path",
        "content://foreign.provider/path#other", "content://foreign.provider",
        "content:///local", "content://a:1111/path", "content://a/".repeat(750)
    )) check(rules.provider(bad, own) == null)

    check(rules.bounded(byteArrayOf().inputStream()) == null)
    check(rules.bounded(ByteArray(rules.LIMIT).inputStream())?.size == rules.LIMIT)
    check(rules.bounded(ByteArray(rules.LIMIT + 1).inputStream()) == null)
    fun gzip(bytes: ByteArray): ByteArray = ByteArrayOutputStream().apply {
        GZIPOutputStream(this).use { it.write(bytes) }
    }.toByteArray()
    val svg = "{\"w\":512,\"h\":512,\"layers\":[{}]}".toByteArray()
    check(rules.tgsDocument(gzip(svg))!!.contentEquals(svg))
    check(rules.tgsDocument(gzip(ByteArray(rules.LIMIT + 1))) == null)
    check(rules.tgsDocument(byteArrayOf(31, -117, 8)) == null)
    val png = byteArrayOf(-119,80,78,71,13,10,26,10,0,0,0,13) + "IHDR....IEND....".toByteArray()
    val webp = "RIFF".toByteArray() + byteArrayOf(8,0,0,0) + "WEBPVP8L".toByteArray()
    val webm = byteArrayOf(0x1a,0x45,-33,-93,-128,0x42,-126,-124) + "webm...V_VP9".toByteArray()
    val samples = mapOf(rules.PNG to png, rules.WEBP to webp, rules.TGS to gzip(svg), rules.WEBM to webm)
    for ((type, bytes) in samples) {
        check(rules.matches(type, bytes))
        check(!rules.matches(type, bytes.copyOf(2)))
        check(!rules.matches(type, byteArrayOf(-1,-40,-1)))
        for (different in rules.types - type) check(!rules.matches(different, bytes))
        check(!rules.matches("image/jpeg", bytes) && !rules.matches("image/*", bytes))
    }
    check(!rules.matches(rules.WEBM, webm.copyOf(13)))
    check(!rules.matches(rules.WEBP, webp + byteArrayOf(1)))
    println("Sticker share policy passed")
}
