package online.pvpnass.client

import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import java.io.File
import java.security.MessageDigest
import java.util.zip.ZipFile

internal class ReleaseProblem(val reason: String) : Exception()

internal fun ensureRelease(condition: Boolean, reason: String) {
    if (!condition) throw ReleaseProblem(reason)
}

@Suppress("DEPRECATION")
internal fun PackageInfo.buildNumber() =
    if (Build.VERSION.SDK_INT >= 28) longVersionCode else versionCode.toLong()

internal data class ReleaseArchive(
    val file: File,
    val version: String,
    val build: Long,
    val digest: String,
    val needsAccess: Boolean,
    val install: Intent?,
) {
    companion object {
        private const val APK = "application/vnd.android.package-archive"
        private const val MAX = 134217728L
        private val hex = Regex("[a-f0-9]{64}")

        fun checkSpace(context: Context, bytes: Long) {
            ensureRelease(bytes in 1..MAX, "archive")
            // Ещё одна копия потребуется установщику. Размер распакованных
            // библиотек проверяем отдельно после чтения архива.
            ensureRelease(context.cacheDir.usableSpace >= 2 * bytes + 16 * 1024 * 1024, "space")
        }

        fun sha256(file: File): String {
            val hash = MessageDigest.getInstance("SHA-256")
            file.inputStream().use { input ->
                val data = ByteArray(128 * 1024)
                while (true) {
                    val count = input.read(data)
                    if (count < 0) break
                    hash.update(data, 0, count)
                }
            }
            return hash.digest().joinToString("") { "%02x".format(it.toInt() and 255) }
        }

        fun accessIntent(context: Context) = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
            Uri.parse("package:${context.packageName}"))

        @Suppress("DEPRECATION")
        private fun systemInstaller(context: Context, file: File): Intent? {
            val uri = FileProvider.getUriForFile(context, "${context.packageName}.updates", file)
            val view = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, APK)
                clipData = ClipData.newRawUri("APK", uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                putExtra(Intent.EXTRA_RETURN_RESULT, true)
            }
            val pm = context.packageManager
            val flags = PackageManager.MATCH_DEFAULT_ONLY or PackageManager.MATCH_SYSTEM_ONLY
            val handler = pm.resolveActivity(view, flags)?.activityInfo
                ?: pm.queryIntentActivities(view, flags).singleOrNull()?.activityInfo
            return handler?.let { view.setPackage(it.packageName) }
        }

        @Suppress("DEPRECATION")
        fun verify(context: Context, args: Map<*, *>): ReleaseArchive {
            val file = File(args["path"] as? String ?: throw ReleaseProblem("archive")).canonicalFile
            val folder = file.parentFile ?: throw ReleaseProblem("archive")
            val root = File(context.cacheDir, "pvpnass-updates").canonicalFile
            val bytes = (args["size"] as? Number)?.toLong()
            val expected = args["digest"] as? String ?: throw ReleaseProblem("digest")
            ensureRelease(folder.parentFile == root && folder.name.startsWith("stage-") &&
                file.isFile && file.length() in 1..MAX && file.length() == bytes, "archive")
            val version = args["version"] as? String ?: throw ReleaseProblem("version")
            val release = ReleaseVersion.androidVersion(version) ?: throw ReleaseProblem("version")
            ensureRelease(!release.preview || args["beta"] == true, "version")
            val abi = args["abi"] as? String ?: throw ReleaseProblem("abi")
            ensureRelease(abi in setOf("arm64-v8a", "armeabi-v7a", "x86_64") &&
                abi in Build.SUPPORTED_ABIS, "abi")
            ensureRelease(file.name == "PVPNASS-$version-android-$abi.apk" ||
                file.name == "PVPNASS-$version-android-universal.apk", "archive")
            val address = args["url"] as? String ?: throw ReleaseProblem("archive")
            ensureRelease(InstallPolicy.permits(address) && address.startsWith("https://github.com/") &&
                (address.endsWith("/v$version/${file.name}") ||
                    address.endsWith("/v$version-android/${file.name}")), "archive")
            ensureRelease(hex.matches(expected) && sha256(file) == expected, "digest")

            // Просим Android проверить подпись APK, включая доказательство
            // ротации. Хеша из того же источника для этого недостаточно.
            val pm = context.packageManager
            val flags = if (Build.VERSION.SDK_INT >= 28) PackageManager.GET_SIGNING_CERTIFICATES
                else PackageManager.GET_SIGNATURES
            val current = pm.getPackageInfo(context.packageName, flags)
            val next = pm.getPackageArchiveInfo(file.path, flags) ?: throw ReleaseProblem("archive")
            val oldVersion = ReleaseVersion.parse(ReleaseVersion.installed(
                current.versionName.orEmpty(), current.buildNumber()))
            ensureRelease(oldVersion != null && release > oldVersion &&
                ReleaseVersion.installed(next.versionName.orEmpty(), next.buildNumber()) == version,
                "version")
            fun signers(info: PackageInfo) = if (Build.VERSION.SDK_INT >= 28)
                info.signingInfo?.apkContentsSigners.orEmpty().toSet() else info.signatures.orEmpty().toSet()
            val history = if (Build.VERSION.SDK_INT >= 28)
                next.signingInfo?.signingCertificateHistory.orEmpty().toList() else emptyList()
            ensureRelease(InstallPolicy.signersCompatible(signers(current), signers(next), history), "signature")

            val native = mutableSetOf<String>()
            var expanded = 0L
            ZipFile(file).use { zip ->
                val prefix = "lib/$abi/"
                for (entry in zip.entries()) {
                    if (!entry.name.startsWith(prefix) || !entry.name.endsWith(".so")) continue
                    ensureRelease(entry.size in 1..1073741824L &&
                        native.add(entry.name.removePrefix(prefix)), "abi")
                    expanded += entry.size
                    ensureRelease(expanded <= 1073741824L, "archive")
                }
            }
            val compatible = native.containsAll(listOf("libflutter.so", "libgojni.so", "libapp.so"))
            InstallPolicy.problem(context.packageName, next.packageName,
                current.buildNumber(), next.buildNumber(), Build.VERSION.SDK_INT,
                next.applicationInfo?.minSdkVersion ?: -1, compatible, file.usableSpace,
                file.length(), expanded)?.let { throw ReleaseProblem(it) }
            val needsAccess = Build.VERSION.SDK_INT >= 26 && !pm.canRequestPackageInstalls()
            if (needsAccess) ensureRelease(accessIntent(context).resolveActivity(pm) != null, "access")
            val target = systemInstaller(context, file)
            ensureRelease(target != null || Build.VERSION.SDK_INT >= 31, "handler")
            return ReleaseArchive(file, version, next.buildNumber(), expected, needsAccess, target)
        }
    }
}
