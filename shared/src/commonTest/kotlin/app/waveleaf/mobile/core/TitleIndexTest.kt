package app.waveleaf.mobile.core

import kotlin.test.*

class TitleIndexTest {
    private fun song(key: Int, title: String) = Song(key.toString(), title, "", "", 6000, false)

    @Test
    fun shortAndSingleSectionListsKeepTheirOriginalOrder() {
        val one = List(TitleIndex.MINIMUM) { song(it, "歌$it") }
        val short = one.drop(1)
        assertSame(short, TitleIndex.group(short) { error("unnecessary lookup") }.rows)
        var calls = 0
        val all =
            TitleIndex.group(one) {
                calls++
                'g'
            }
        assertEquals(1, calls)
        assertSame(one, all.rows)
        assertTrue(all.jumps.isEmpty())
    }

    @Test
    fun groupBoundariesAreStableAndOnlyNonemptyInitialsAreReturned() {
        val names = listOf("星光", " ９月", "apple", "小路", "🎻", "  ", "Ａ", "1", "草")
        val songs = List(27) { song(it, names[it % names.size]) }
        val index =
            TitleIndex.group(songs) {
                when (it) {
                    '星',
                    '小' -> 'X'
                    '草' -> 'C'
                    'Ａ' -> 'A'
                    else -> null
                }
            }
        assertEquals(listOf("0–9", "A", "C", "X", "#"), index.jumps.map { it.label })
        assertEquals(listOf(0, 6, 12, 15, 21), index.jumps.map { it.position })
        assertEquals(listOf(1, 7, 10, 16, 19, 25), index.rows.take(6).map { it.id.toInt() })
        assertEquals(0, index.sectionAt(-1))
        assertEquals(3, index.sectionAt(20))
        assertEquals(4, index.sectionAt(21))
        assertEquals(songs.toSet(), index.rows.toSet())
    }
}
