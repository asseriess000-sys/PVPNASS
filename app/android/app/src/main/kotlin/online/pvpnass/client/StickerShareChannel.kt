package online.pvpnass.client

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.util.JsonReader
import android.util.JsonToken
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ArrayBlockingQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit

/** Непостоянный почтовый ящик для одного явного «Поделиться». В Flutter
 * уходят только байты или ссылка на набор. URI остаётся внутри Android.
 * Чтение не использует очередь VPN, файлы приложения и сетевой клиент. */
internal class StickerShareChannel(context: Context, messenger: BinaryMessenger) {
    private val app = context.applicationContext
    private val channel = MethodChannel(messenger, "pvpnass/sticker-share")
    private val main = Handler(Looper.getMainLooper())
    private val slot = StickerSlot()
    private val expire = Runnable { clear() }

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method != "take") result.notImplemented()
            else {
                val value = slot.take()
                if (value != null) main.removeCallbacks(expire)
                result.success(value)
            }
        }
    }

    fun clear() {
        slot.clear()
        main.removeCallbacks(expire)
    }

    fun detach() {
        clear()
        channel.setMethodCallHandler(null)
    }

    fun receive(intent: Intent) {
        val task = slot.clear()
        main.removeCallbacks(expire)
        // Даже явный Intent с неверными полями не должен нарушить запуск.
        runCatching {
            if (intent.action != Intent.ACTION_SEND || intent.data != null ||
                intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
            val type = intent.type ?: return
            val clip = intent.clipData
            if (clip != null && (clip.itemCount != 1 || clip.getItemAt(0).intent != null)) return
            if (type == StickerSharePolicy.TEXT) {
                if (intent.hasExtra(Intent.EXTRA_STREAM) || clip?.getItemAt(0)?.uri != null) return
                val url = StickerSharePolicy.link(intent.getCharSequenceExtra(Intent.EXTRA_TEXT)) ?: return
                offer(task, mapOf("mime" to type, "url" to url))
                return
            }
            if (type !in StickerSharePolicy.types ||
                intent.flags and Intent.FLAG_GRANT_READ_URI_PERMISSION == 0) return
            @Suppress("DEPRECATION")
            val uri = if (Build.VERSION.SDK_INT >= 33)
                intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            else intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
            if (uri == null || clip != null && clip.getItemAt(0).uri != uri) return
            val authority = StickerSharePolicy.provider(uri.toString(), app.packageName) ?: return
            if (authority != uri.authority) return
            main.postDelayed(expire, 15_000)
            reader.execute {
                val data = runCatching { read(uri, authority, type) }.getOrNull()
                main.post {
                    if (data != null) {
                        offer(task, mapOf("mime" to type, "bytes" to data))
                    }
                }
            }
        }
    }

    private fun offer(task: Long, value: Map<String, Any>) {
        if (!slot.offer(task, value)) return
        main.removeCallbacks(expire)
        main.postDelayed(expire, 60_000)
        channel.invokeMethod("ready", null)
    }

    @Suppress("DEPRECATION")
    private fun read(uri: Uri, authority: String, type: String): ByteArray? {
        // Проверяем именно временный доступ к этому URI. Общих полномочий
        // приложения или одного выставленного отправителем флага мало.
        val uid = Process.myUid()
        if (app.checkUriPermission(uri, Process.myPid(), uid, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            != PackageManager.PERMISSION_GRANTED) return null
        val provider = app.packageManager.resolveContentProvider(authority, 0) ?: return null
        if (provider.applicationInfo.uid == uid) return null
        val resolver = app.contentResolver
        if (resolver.getType(uri) != type) return null
        val payload = resolver.openAssetFileDescriptor(uri, "r")?.use { file ->
            // Не ждём бесконечные pipe-потоки в произвольном провайдере.
            if (file.parcelFileDescriptor.statSize < 0 ||
                file.length !in 1L..StickerSharePolicy.LIMIT.toLong()) return null
            file.createInputStream().use(StickerSharePolicy::bounded)
        } ?: return null
        if (!StickerSharePolicy.matches(type, payload)) return null
        return when (type) {
            StickerSharePolicy.PNG, StickerSharePolicy.WEBP -> {
                val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeByteArray(payload, 0, payload.size, options)
                payload.takeIf {
                    options.outMimeType == type && options.outHeight in 1..2048 &&
                        options.outWidth in 1..2048
                }
            }
            StickerSharePolicy.TGS -> payload.takeIf { animation(it) }
            StickerSharePolicy.WEBM -> payload
            else -> null
        }
    }

    private fun animation(payload: ByteArray): Boolean {
        val doc = StickerSharePolicy.tgsDocument(payload) ?: return false
        return JsonReader(doc.inputStream().reader(Charsets.UTF_8)).use { json ->
            var width = 0
            var height = 0
            var layers = false
            json.beginObject()
            while (json.hasNext()) {
                when (json.nextName()) {
                    "w" -> width = json.nextInt()
                    "h" -> height = json.nextInt()
                    "layers" -> {
                        json.beginArray()
                        layers = json.hasNext()
                        while (json.hasNext()) json.skipValue()
                        json.endArray()
                    }
                    else -> json.skipValue()
                }
            }
            json.endObject()
            width in 1..2048 && height in 1..2048 && layers && json.peek() == JsonToken.END_DOCUMENT
        }
    }

    companion object {
        // Одна задача и одно место ожидания на весь процесс, даже если
        // внешний ContentProvider не отвечает. В простое поток завершается.
        private val reader = ThreadPoolExecutor(
            0, 1, 15, TimeUnit.SECONDS, ArrayBlockingQueue(1),
            ThreadPoolExecutor.DiscardOldestPolicy()
        )
    }
}
