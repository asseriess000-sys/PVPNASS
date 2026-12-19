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
