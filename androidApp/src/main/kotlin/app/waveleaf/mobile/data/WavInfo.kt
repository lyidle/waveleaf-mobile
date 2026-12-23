package app.waveleaf.mobile.data

import android.content.ContentResolver
import android.net.Uri
import app.waveleaf.mobile.core.WavTags
import java.io.DataInputStream

/** Inspect the bounded RIFF metadata area. Never copy the audio payload. */
internal fun ContentResolver.waveInfo(uri: Uri): Map<String, String> = runCatching {
    DataInputStream(requireNotNull(openInputStream(uri))).use(::readWaveInfo)
}
    .getOrDefault(emptyMap())

internal fun readWaveInfo(input: DataInputStream): Map<String, String> {
    try {
        val header = ByteArray(12)
        input.readFully(header)
        if (header.decodeToString(0, 4) != "RIFF" || header.decodeToString(8, 12) != "WAVE")
            return emptyMap()
        var remaining = WavTags.size(header, 4) - 4
        val chunk = ByteArray(8)
        repeat(128) {
            if (remaining < 8) return emptyMap()
            input.readFully(chunk)
            val size = WavTags.size(chunk, 4)
            val padded = size + size % 2
            remaining -= 8 + padded
            if (remaining < 0) return emptyMap()
            if (chunk.decodeToString(0, 4) == "LIST" && size in 4..WavTags.LIMIT.toLong()) {
                val bytes = ByteArray(size.toInt())
                input.readFully(bytes)
                val tags = WavTags.parse(bytes)
                if (tags.isNotEmpty()) return tags
                if (size % 2 == 1L) input.readByte()
            } else {
                var left = padded
                // Document providers may skip fewer bytes than requested. Never read the audio into
                // memory.
                var attempts = 0
                while (left > 0) {
                    val skipped = input.skip(left)
                    if (skipped <= 0 || ++attempts > 32) return emptyMap()
                    left -= skipped
                }
            }
        }
    } catch (_: java.io.EOFException) {
        return emptyMap()
    }
    return emptyMap()
}
