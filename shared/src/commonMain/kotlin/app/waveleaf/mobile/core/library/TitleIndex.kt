package app.waveleaf.mobile.core

data class TitleJump(val label: String, val position: Int)

class TitleIndex(val rows: List<Song>, val jumps: List<TitleJump> = emptyList()) {
    fun sectionAt(position: Int): Int =
        jumps.indexOfLast { it.position <= position }.coerceAtLeast(0)

    companion object {
        const val MINIMUM = 24
        private const val DIGITS = "0–9"
        private val labels = listOf(DIGITS) + ('A'..'Z').map { it.toString() } + "#"

        /** Keep the existing order for equal initials. Only the platform supplies collation. */
        fun group(songs: List<Song>, initial: (Char) -> Char?): TitleIndex {
            if (songs.size < MINIMUM) return TitleIndex(songs)
            val cache = mutableMapOf<Char, String>()
            val buckets = mutableMapOf<String, MutableList<Song>>()
            for (song in songs) {
                val first = song.title.firstOrNull { !it.isWhitespace() }
                val label =
                    when {
                        first == null || first.isSurrogate() -> "#"
                        first in '0'..'9' || first in '０'..'９' -> DIGITS
                        else ->
                            cache[first]
                                ?: run {
                                    val key =
                                        first.uppercaseChar().takeIf { it in 'A'..'Z' }
                                            ?: initial(first)
                                    val value =
                                        key?.uppercaseChar()?.takeIf { it in 'A'..'Z' }?.toString()
                                            ?: "#"
                                    if (cache.size < 4096) cache[first] = value
                                    value
                                }
                    }
                buckets.getOrPut(label) { mutableListOf() }.add(song)
            }
            if (buckets.size < 2) return TitleIndex(songs)
            val rows = ArrayList<Song>(songs.size)
            val jumps = ArrayList<TitleJump>(buckets.size)
            for (label in labels) {
                val group = buckets[label] ?: continue
                jumps.add(TitleJump(label, rows.size))
                rows.addAll(group)
            }
            return TitleIndex(rows, jumps)
        }
    }
}
