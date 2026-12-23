package app.waveleaf.mobile.core

const val LYRIC_LIMIT = 512 * 1024

class Line(val milliseconds: Long, val text: String)

class Lyrics private constructor(val lines: List<Line>, val timed: Boolean) {
    fun index(position: Long): Int {
        if (!timed) return -1
        var left = 0
        var right = lines.size
        while (left < right) {
            val pivot = (left + right) / 2
            if (lines[pivot].milliseconds <= position) left = pivot + 1 else right = pivot
        }
        return left - 1
    }

    companion object {
        private val time = Regex("\\[(\\d{1,4}):([0-5]\\d)(?:[.:](\\d{1,3}))?]")
        private val offset = Regex("\\[offset:([+-]?\\d{1,7})]", RegexOption.IGNORE_CASE)
        private val tag = Regex("^\\[[a-zA-Z]+:.*]$")

        fun parse(raw: String): Lyrics {
            val plain = mutableListOf<Line>()
            val indexed = mutableListOf<Line>()
            val text = raw.take(LYRIC_LIMIT).removePrefix("\uFEFF")
            val shift = offset.find(text)?.groupValues?.get(1)?.toLongOrNull() ?: 0L
            var remaining = LYRIC_LIMIT
            for (line in text.lineSequence().take(12000)) {
                var at = 0
                val stamps = mutableListOf<Long>()
                val trimmed = line.trim()
                while (stamps.size < 32) {
                    val stamp = time.matchAt(trimmed, at) ?: break
                    val (m, s, ms) = stamp.destructured
                    stamps +=
                        (m.toLong() * 60000 + s.toLong() * 1000 + ms.padEnd(3, '0').toLong() -
                                shift)
                            .coerceAtLeast(0)
                    at = stamp.range.last + 1
                }
                val lyric = trimmed.drop(at).trim()
                if (lyric.isEmpty() || tag.matches(lyric)) continue
                if (stamps.isEmpty()) plain += Line(-1, lyric)
                else
                    for (stamp in stamps) {
                        remaining -= lyric.length
                        if (remaining < 0 || indexed.size >= 16000) break
                        indexed += Line(stamp, lyric)
                    }
                if (remaining < 0 || indexed.size >= 16000) break
            }
            if (indexed.isEmpty()) return Lyrics(plain, false)
            val grouped =
                indexed
                    .groupBy { it.milliseconds }
                    .map { (ms, entries) ->
                        Line(ms, entries.map { it.text }.distinct().joinToString("\n"))
                    }
                    .sortedBy { it.milliseconds }
            return Lyrics(grouped, true)
        }
    }
}
