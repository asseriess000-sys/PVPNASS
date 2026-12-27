package online.pvpnass.client

// Порядок версий совпадает с ReleaseVersion во Flutter. Уведомления
// показываем только для готового файла под конкретную архитектуру.
internal class ReleaseVersion private constructor(
    val name: String, private val order: List<Int>
) : Comparable<ReleaseVersion> {
    val preview get() = order[3] < 2
    override fun compareTo(other: ReleaseVersion): Int {
        for (i in order.indices) {
            val result = order[i].compareTo(other.order[i])
            if (result != 0) return result
        }
        return 0
    }

    companion object {
        // Пакеты с числовым versionName, в том числе тестовые APK.
        // Явная версия с суффиксом всегда имеет приоритет.
        fun installed(version: String, code: Long): String {
            val base = version.substringBefore('+')
            val build = (code % 1000).toInt()
            return when {
                base == "1.0.9" && build == 18 -> "1.0.9-beta.1"
                base == "1.0.9" && build == 19 -> "1.0.9-beta.2"
                base == "1.0.0" && build in 5..7 -> "1.0.0-rc.${build - 4}"
                base == "0.1.0" && build in 1..4 -> "0.1.0-beta.${maxOf(build - 1, 1)}"
                else -> base
            }
        }
        // В pubspec и у установленного приложения бывает +build. В GitHub
        // номер сборки в тег и имя APK не входит. Старые теги с -android
        // также соответствуют версии из versionName.
        private val apkTag = Regex("""v(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)(?:-(?:beta|rc)\.[1-9]\d*)?(?:-android)?""")
        fun androidTag(tag: String) = if (apkTag.matches(tag)) parse(tag) else null
        fun androidVersion(name: String) = androidTag("v$name")?.takeIf { it.name == name }

        private val pattern = Regex("""v?((\d+)\.(\d+)\.(\d+)(?:-(beta|rc)\.(\d+))?(?:\+(\d+))?)(?:-android)?""")
        fun parse(tag: String): ReleaseVersion? {
            val m = pattern.matchEntire(tag)?.groupValues ?: return null
            val order = mutableListOf<Int>()
            for (i in 2..7) {
                val n = if (i == 5) when (m[i]) {
                    "beta" -> 0
                    "rc" -> 1
                    else -> 2
                } else if (m[i].isEmpty()) 0 else m[i].toIntOrNull() ?: return null
                order.add(n)
            }
            return ReleaseVersion(m[1], order)
        }
    }
}
