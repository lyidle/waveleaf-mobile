package app.waveleaf.mobile.core

import kotlin.test.*

class WavTagsTest {
    @Test
    fun readsPaddedFieldsAndRejectsInvalidLengths() {
        val info =
            "INFOIART\u0005\u0000\u0000\u0000Iris\u0000\u0000IPRD\u0004\u0000\u0000\u0000Sun\u0000"
                .encodeToByteArray()
        assertEquals(mapOf("IART" to "Iris", "IPRD" to "Sun"), WavTags.parse(info))
        assertTrue(WavTags.parse(info.copyOf(info.size - 1)).isEmpty())
        info[11] = 0xff.toByte()
        assertTrue(WavTags.parse(info).isEmpty())
        assertEquals(4294967295L, WavTags.size(ByteArray(4) { -1 }, 0))
    }
}
