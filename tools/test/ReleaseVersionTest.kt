package online.pvpnass.client

fun main() {
    val sequence = listOf("0.1.0-beta.3", "v1.0.0-beta.12-android", "1.0.0-rc.1", "v1.0.0", "1.0.1", "1.0.5", "1.0.6", "1.1.0", "1.11.0")
        .map { checkNotNull(ReleaseVersion.parse(it)) }
    sequence.zipWithNext().forEach { (first, second) -> check(first < second) }
    check(sequence[2].preview)
    check(!sequence[3].preview)
    check(sequence[1].name == "1.0.0-beta.12")
    check(ReleaseVersion.installed("1.0.9", 2018) == "1.0.9-beta.1")
    check(ReleaseVersion.installed("1.0.9", 4019) == "1.0.9-beta.2")
    for (offset in listOf(0L, 1000L, 2000L, 4000L)) {
        for (beta in 1..2) {
            val build = offset + 17 + beta
            val version = "1.0.9-beta.$beta"
            check(ReleaseVersion.installed(version, build) == version)
            check(ReleaseVersion.installed("$version+$build", build) == version)
            check(ReleaseVersion.installed("1.0.9", build) == version)
        }
    }
    check(ReleaseVersion.installed("1.0.9-beta.10", 2020) == "1.0.9-beta.10")
    check(ReleaseVersion.installed("1.0.9", 2021) == "1.0.9")
    check(ReleaseVersion.installed("1.0.10+20", 2020) == "1.0.10")
    for (version in listOf("0.1.0-beta.1", "1.0.0-rc.3", "1.0.9", "1.0.9-beta.10")) {
        check(ReleaseVersion.androidVersion(version)?.name == version)
        check(ReleaseVersion.androidTag("v$version")?.name == version)
        check(ReleaseVersion.androidTag("v$version-android")?.name == version)
        check(ReleaseVersion.androidTag(version) == null)
    }
    for (version in listOf("1.0.10+20", "1.0.10-beta.1+21", "1.0.10-rc.1+20",
        "1.0.10-beta.0", "1.0.10-rc.01", "01.0.10", "1.00.10", "1.0.010", "1.0.10-windows")) {
        check(ReleaseVersion.androidVersion(version) == null)
        check(ReleaseVersion.androidTag("v$version") == null)
        check(ReleaseVersion.androidTag("v$version-android") == null)
    }
    check(ReleaseVersion.parse("1.0.9-beta.2")!! < ReleaseVersion.parse("1.0.9-beta.10")!!)
    check(ReleaseVersion.parse("1.0.9-beta.10")!! < ReleaseVersion.parse("1.0.9")!!)
    for (tag in listOf("v1.0.0-windows", "v9999999999999.1.1", "1.0", "v1.0.0-other", "1.0.0-rc.1.zip")) {
        check(ReleaseVersion.parse(tag) == null)
    }
    println("Android release order and tags OK")
}
