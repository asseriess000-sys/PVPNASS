package online.pvpnass.client

fun main() {
    installerResults()
    installerCancellation()
    val old = "a".repeat(64)
    check(InstallPolicy.fingerprint(old))
    check(InstallPolicy.fingerprint("v2:$old"))
    check(!InstallPolicy.fingerprint("v3:$old"))
    check(!InstallPolicy.fingerprint("V2:$old"))
    check(!InstallPolicy.fingerprint("v2:" + "0".repeat(63)))
    check(InstallPolicy.preferFileInstaller("Xiaomi", "Redmi", 35, true))
    check(InstallPolicy.preferFileInstaller("OEM", "POCO", 33, true))
    check(InstallPolicy.preferFileInstaller("redmi", "generic", 30, true))
    check(InstallPolicy.preferFileInstaller("Google", "google", 24, true))
    check(InstallPolicy.preferFileInstaller("Samsung", "samsung", 35, false))
    check(!InstallPolicy.preferFileInstaller("Samsung", "samsung", 35, true))
    check(!InstallPolicy.preferFileInstaller("Google", "google", 31, true))
    check(InstallPolicy.offerSystemInstaller(verified = true, prompted = false, external = false))
    check(!InstallPolicy.offerSystemInstaller(verified = false, prompted = false, external = false))
    check(!InstallPolicy.offerSystemInstaller(verified = true, prompted = true, external = false))
    check(!InstallPolicy.offerSystemInstaller(verified = true, prompted = false, external = true))
    val installed = setOf("present")
    val rotated = setOf("next")
    check(InstallPolicy.signersCompatible(installed, installed, emptyList()))
    check(InstallPolicy.signersCompatible(installed, rotated, listOf("earlier", "present", "next")))
    check(!InstallPolicy.signersCompatible(installed, rotated, listOf("earlier", "next")))
    check(!InstallPolicy.signersCompatible(rotated, installed, listOf("earlier", "present")))
    check(!InstallPolicy.signersCompatible(installed, rotated, listOf("next", "present")))
    check(!InstallPolicy.signersCompatible(emptySet<String>(), emptySet(), emptyList()))
    check(!InstallPolicy.signersCompatible(setOf("present", "second"), rotated, listOf("present", "next")))
    check(InstallPolicy.signersCompatible(setOf("a", "b"), setOf("b", "a"), emptyList()))
    check(!InstallPolicy.signersCompatible(installed, setOf("present", "next"), emptyList()))
    fun reject(id: String = "test", old: Long = 2018, next: Long = 2019, sdk: Int = 24,
               abi: Boolean = true, available: Long = 1000000000) =
        InstallPolicy.problem("test", id, old, next, 35, sdk, abi, available, 50000000, 80000000)
    check(reject() == null)
    check(reject(id = "other") == "package")
    check(reject(old = 2019) == "version")
    check(reject(next = 2017) == "version")
    check(reject(sdk = 36) == "sdk")
    check(reject(abi = false) == "abi")
    check(reject(available = 1) == "space")
    check(reject(available = 100000000) == "space")
    check(InstallPolicy.route("connected") == InstallPolicy.Route.XRAY)
    check(InstallPolicy.route("disconnected", idle = true) == InstallPolicy.Route.PLATFORM)
    check(InstallPolicy.route("disconnected", idle = false) == InstallPolicy.Route.BLOCKED)
    check(InstallPolicy.route("disconnected", "cleanupFailed", idle = true) == InstallPolicy.Route.BLOCKED)
    check(InstallPolicy.route("error", "permissionDenied", idle = true) == InstallPolicy.Route.PLATFORM)
    check(InstallPolicy.route("error", "permissionDenied") == InstallPolicy.Route.BLOCKED)
    check(InstallPolicy.route("error", "cleanupFailed", idle = true) == InstallPolicy.Route.BLOCKED)
    check(InstallPolicy.route("error", "connectionLost", idle = true) == InstallPolicy.Route.BLOCKED)
    for (phase in listOf("connecting", "disconnecting", "error", "unknown", null)) {
        check(InstallPolicy.route(phase) == InstallPolicy.Route.BLOCKED)
    }
    val address = "https://api.github.com/repos/asseriess000-sys/PVPNASS/releases?per_page=100&page=3"
    check(InstallPolicy.permits(address))
    check(InstallPolicy.permits("https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.9/PVPNASS-1.0.9-android-arm64-v8a.apk"))
    val downloads = "https://github.com/asseriess000-sys/PVPNASS/releases/download"
    check(InstallPolicy.permits("$downloads/v0.1.0-beta.1-android/PVPNASS-0.1.0-beta.1-android-universal.apk"))
    check(!InstallPolicy.permits("$downloads/v1.0.10+20/PVPNASS-1.0.10+20-android-arm64-v8a.apk"))
    check(!InstallPolicy.permits("$downloads/v1.0.9/PVPNASS-1.0.10-android-arm64-v8a.apk"))
    check(!InstallPolicy.permits("$downloads/v1.0.9/PVPNASS-1.0.9-other.exe"))
    val cdn = "https://release-assets.githubusercontent.com/temp?sig=test"
    check(!InstallPolicy.permits(cdn))
    check(InstallPolicy.permits(cdn, redirect = true))
    val geoApi = "https://api.github.com/repos/XTLS/Xray-rules-dat/releases/latest"
    val geoip = "https://github.com/XTLS/Xray-rules-dat/releases/download/20261227101001/geoip-lite.dat"
    val geosite = geoip.replace("geoip-lite.dat", "geosite.dat")
    for (url in listOf(geoApi, geoip, geosite)) {
        check(InstallPolicy.permits(url, geo = true))
        check(!InstallPolicy.permits(url))
    }
    check(!InstallPolicy.permits(cdn, geo = true))
    check(InstallPolicy.permits(cdn, geo = true, redirect = true))
    check(!InstallPolicy.permits(cdn.replace("release-assets.", "objects."), geo = true, redirect = true))
    for (url in listOf(address, geoApi + "?other=1", geoip + "?other=1",
            geoip.replace("geoip-lite", "geoip"), geoip.replace("202612", "2026"),
            geosite.replace("202612", "v202612"), geosite.replace("XTLS", "other"))) {
        check(!InstallPolicy.permits(url, geo = true))
    }
    for (invalid in listOf(address.replace("https:", "http:"), address + "#bad", address + "&extra=1",
        address.replace("page=3", "page=0"), address.replace("github.com", "github.com.evil.invalid"),
        address.replace("api.", "user@api."), address.replace("PVPNASS", "OtherApp"),
        "https://objects.githubusercontent.com:8443/file", "https://github.com/download/file")) {
        check(!InstallPolicy.permits(invalid))
    }
    println("Android installer policy OK")
}

private fun installerResults() {
    val activity = Any()
    val other = Any()
    val access = ReleasePrompt.Step.ACCESS
    val install = ReleasePrompt.Step.INSTALL
    for (step in listOf(access, install)) {
        val expired = ReleasePrompt(activity)
        val oldCode = expired.begin(step)
        expired.cancel() // тайм-аут либо detach
        val retry = ReleasePrompt(activity)
        val freshCode = retry.begin(step)
        // Запоздалый результат старой попытки на том же Activity.
        check(retry.take(activity, oldCode) == null)
        check(expired.take(activity, oldCode) == null)
        check(retry.take(other, freshCode) == null)
        check(retry.take(activity, freshCode) == step)
        check(retry.take(activity, freshCode) == null)
    }

    val flow = ReleasePrompt(activity)
    val settings = flow.begin(access)
    check(flow.take(activity, settings) == access)
    val installer = flow.begin(install)
    check(settings != installer)
    // Возврат из настроек не должен отменять уже открытый установщик.
    for (code in listOf(settings, 403, 404, 0x3900, 0x5100, -1)) {
        check(flow.take(activity, code) == null)
    }
    check(flow.take(activity, installer) == install)
    val recreated = ReleasePrompt(other)
    val next = recreated.begin(install)
    check(recreated.take(other, installer) == null)
    check(recreated.take(activity, next) == null)
    check(recreated.take(other, next) == install)
    println("Android installer late, duplicate and detached results OK")
}

private fun installerCancellation() {
    val snapshot = mapOf<String, Any?>("phase" to "disconnected", "stopEpoch" to 3L,
        "sessionSeq" to 91L, "eventSeq" to 100L)
    fun offer(active: Boolean = true, manual: Boolean = false, idle: Boolean = true,
              state: Map<String, Any?> = snapshot) = InstallPolicy.offerReconnect(
        active = active, manual = manual, idle = idle, epoch = 3L, sequence = 91L, state = state)
    check(offer())
    check(offer(state = snapshot + ("eventSeq" to 105L)))
    check(!offer(active = false))
    check(!offer(manual = true))
    check(!offer(idle = false))
    for (phase in listOf("connecting", "connected", "disconnecting", "error")) {
        check(!offer(state = snapshot + ("phase" to phase)))
    }
    check(!offer(state = snapshot + ("error" to "cleanupFailed")))
    check(!offer(state = snapshot + ("error" to "permissionRevoked")))
    check(!offer(state = snapshot + ("stopEpoch" to 4L)))
    check(!offer(state = snapshot + ("sessionSeq" to 97L)))
    check(!offer(state = snapshot - "sessionSeq"))
    check(!offer(state = snapshot - "stopEpoch"))
    println("Android external installer cancellation policy OK")
}
