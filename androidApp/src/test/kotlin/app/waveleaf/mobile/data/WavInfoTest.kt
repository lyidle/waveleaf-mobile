package app.waveleaf.mobile.data

import java.io.ByteArrayInputStream
import java.io.DataInputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.test.*

class WavInfoTest {
    private fun number(size: Int) =
        ByteBuffer.allocate(4).order(ByteOrder.LITTLE_ENDIAN).putInt(size).array()

    private fun chunk(key: String, payload: ByteArray) =
        key.encodeToByteArray() + number(payload.size) + payload + ByteArray(payload.size % 2)

    private val tags =
        chunk(
            "LIST",
            "INFO".encodeToByteArray() +
                chunk("INAM", "Morning".encodeToByteArray()) +
                chunk("IART", "清风".encodeToByteArray()),
        )

    private fun wave(data: ByteArray) = chunk("RIFF", "WAVE".encodeToByteArray() + data)

    private fun read(data: ByteArray) = readWaveInfo(DataInputStream(data.inputStream()))

    @Test
    fun handlesPadBytesAndPartialSkipsWithoutReadingSamples() {
        val bytes = wave(chunk("data", ByteArray(27)) + tags)
        val stream =
            object : ByteArrayInputStream(bytes) {
                override fun skip(n: Long) = super.skip(n.coerceAtMost(6L))

                override fun read(b: ByteArray, off: Int, len: Int): Int {
                    check(pos !in 20..47)
                    return super.read(b, off, len)
                }
            }
        assertEquals(
            mapOf("INAM" to "Morning", "IART" to "清风"),
            readWaveInfo(DataInputStream(stream)),
        )
    }

    @Test
    fun doesNotTrustTruncatedOversizedOrOutOfContainerTags() {
        val file = wave(tags)
        for (length in file.indices) assertTrue(read(file.copyOf(length)).isEmpty())
        assertTrue(read(wave(byteArrayOf()) + tags).isEmpty())
        assertTrue(read(wave("data".encodeToByteArray() + number(-1) + tags)).isEmpty())
        assertTrue(read(wave(chunk("LIST", ByteArray(65540)) + tags)).isNotEmpty())
        assertTrue(read(wave(ByteArray(128 * 8) + tags)).isEmpty())
    }
}
