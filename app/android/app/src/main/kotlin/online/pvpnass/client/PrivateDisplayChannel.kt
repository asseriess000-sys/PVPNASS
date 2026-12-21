package online.pvpnass.client

import android.view.Window
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** No credentials cross the Flutter channel. Only the owning window is affected. */
internal class PrivateDisplayChannel(private val window: Window, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "pvpnass/private-display")
    private val flag = WindowManager.LayoutParams.FLAG_SECURE
    private var addedHere = false

    init {
        channel.setMethodCallHandler { call, result ->
            val enabled = call.arguments as? Boolean
            if (call.method != "protect" || enabled == null) {
                result.notImplemented()
            } else {
                result.success(runCatching { protect(enabled) }.getOrDefault(false))
            }
        }
    }

    private fun isSecure() = window.attributes.flags and flag != 0

    private fun protect(enabled: Boolean): Boolean {
        if (enabled) {
            if (!isSecure()) {
                addedHere = true
                window.addFlags(flag)
            }
            return isSecure()
        }
        // Never clear a flag originally set by another component.
        if (addedHere) {
            window.clearFlags(flag)
            addedHere = isSecure()
        }
        return !addedHere
    }

    fun detach() {
        channel.setMethodCallHandler(null)
        runCatching { protect(false) }
    }
}
