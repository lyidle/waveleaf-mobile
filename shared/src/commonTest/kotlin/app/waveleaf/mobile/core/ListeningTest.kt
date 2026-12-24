package app.waveleaf.mobile.core

import kotlin.test.*

class ListeningTest {
    @Test
    fun editingAPlaylistKeepsMembershipAndOrder() {
        val ids = listOf("c", "b", "a")
        val extended = PlaylistOrder.append(ids, listOf("b", "d", "d", "f", ""))
        assertEquals(listOf("c", "b", "a", "d", "f"), extended)
        assertEquals(listOf("c", "a", "b"), PlaylistOrder.move(ids, "a", -1))
        assertEquals(listOf("b", "c", "a"), PlaylistOrder.move(ids, "c", 1))
        assertEquals(ids, PlaylistOrder.move(ids, "c", -1))
        assertEquals(ids, PlaylistOrder.move(ids, "x", 1))
        assertEquals(listOf("c", "b", "a"), ids)
    }
}
