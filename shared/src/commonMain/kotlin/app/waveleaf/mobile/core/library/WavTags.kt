package app.waveleaf.mobile.core

/** RIFF strings are byte-aligned, with one pad byte after each odd-sized chunk. */
object WavTags {
    const val LIMIT = 64 * 1024

    fun size(bytes: ByteArray, at: Int): Long {
        if (at < 0 || at > bytes.size - 4) return -1
        var value = 0L
        for (i in 0..3) value = value or ((bytes[at + i].toLong() and 255) shl (i * 8))
        return value
    }

    fun parse(info: ByteArray): Map<String, String> {
        if (info.size !in 4..LIMIT || info.decodeToString(0, 4) != "INFO") return emptyMap()
        val tags = mutableMapOf<String, String>()
        var at = 4
        while (at <= info.size - 8) {
            val name = info.decodeToString(at, at + 4)
            val length = size(info, at + 4)
            at += 8
            if (length !in 0..(info.size - at).toLong()) return emptyMap()
            val end = at + length.toInt()
            if (name in listOf("INAM", "IART", "IPRD") && length in 1..1024) {
                val text = info.decodeToString(at, end).substringBefore('\u0000').trim().take(240)
                if (text.isNotBlank() && '\uFFFD' !in text) tags[name] = text
            }
            at = end + (length.toInt() and 1)
        }
        return tags
    }
}
