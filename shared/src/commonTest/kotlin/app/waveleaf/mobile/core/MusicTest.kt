package app.waveleaf.mobile.core

import kotlin.test.*

class MusicTest {
    @Test
    fun filteredQueueIsStableAndNeverDuplicates() {
        val songs =
            listOf(
                Song("a", "往事", "听澜", "山海", 20000, true),
                Song("b", "Rain", "春", "蓝", 30000, false),
            )
        assertSame(songs, Music.select(songs, "   ", "all", ""))
        assertEquals(listOf(songs.last()), Music.select(songs, "  rain   蓝  ", "album", "蓝"))
        assertTrue(Music.select(songs, "Rain", "artist", "听澜").isEmpty())
        val queue = Queue()
        val filtered = Music.select(songs, "山海 听", "favorites", "")
        assertEquals(1, filtered.size)
        assertEquals(1, Music.select(songs, "rain", "artist", "春").size)
        assertTrue(queue.replace(Music.queue(filtered), "a"))
        queue.insertNext("b")
        queue.insertNext("b")
        assertEquals(listOf("a", "b"), queue.ids())
        assertEquals("b", queue.advance(true, true))
        assertNull(queue.advance(true, true))
        assertEquals("a", queue.advance(true, false))
        assertTrue(queue.setMode("one"))
        assertEquals("a", queue.advance(true, true))
        queue.remove("a")
        assertEquals("b", queue.current)
        queue.remove("b")
        assertNull(queue.advance(true, false))
        assertEquals("61:03", Music.clock(3663000))
    }

    @Test
    fun drawerSelectionAndRemovalKeepTheRestOfTheShuffleRun() {
        val q = Queue()
        val ids = listOf("a", "b", "c", "d", "e")
        q.replace(ids, "a")
        q.setMode("shuffle")
        q.insertNext("d")
        assertFalse(q.select("missing"))
        assertTrue(q.select("b"))
        assertEquals("a", q.advance(false, false))
        assertEquals("b", q.advance(true, false))
        q.remove("e")
        assertEquals("b", q.current)
        assertEquals("d", q.advance(true, true))
        q.remove("d")
        assertEquals("c", q.current)
        assertEquals("b", q.advance(false, false))
        assertEquals(listOf("a", "b", "c"), q.ids())
    }

    @Test
    fun appendingMovesOneCopyToTheEndWithoutInterruptingTheCurrentSong() {
        val q = Queue()
        q.append("a")
        q.append("b")
        q.append("c")
        q.append("b")
        q.append("a")
        q.append("")
        assertEquals("a", q.current)
        assertEquals(listOf("a", "c", "b"), q.ids())
        q.setMode("shuffle")
        q.append("d")
        q.insertNext("b")
        assertEquals("b", q.advance(true, true))
        assertEquals("c", q.advance(true, true))
        assertEquals("d", q.advance(true, true))
    }

    @Test
    fun batchAppendPreservesOneCurrentAndTheDisplayOrder() {
        val q = Queue()
        q.appendAll(listOf("b", "a", "b", "", "c"))
        assertEquals("b", q.current)
        assertEquals(listOf("b", "a", "c"), q.ids())
        q.setMode("shuffle")
        q.appendAll(listOf("c", "d", "a", "b", "c"))
        assertEquals(listOf("b", "c", "d", "a"), q.ids())
        assertEquals(listOf("c", "d", "a"), List(3) { q.advance(true, true) })
    }

    @Test
    fun shuffleDoesNotRepeatAndCanGoBack() {
        val q = Queue()
        q.replace(listOf("a", "b", "c"), "a")
        q.setMode("shuffle")
        val b = q.advance(true, true)
        val c = q.advance(true, true)
        assertEquals(3, setOf("a", b, c).size)
        assertEquals(b, q.advance(false, false))
        assertEquals(c, q.advance(true, false))
        assertFalse(q.setMode("bad"))
    }

    @Test
    fun multipleTimestampsOffsetTranslationsAndSeek() {
        val lrc =
            Lyrics.parse("[ar:示例]\n[offset:50]\n[00:01.1][00:10.050]hello\n[00:01.10]你好\n[00:02]山川")
        assertTrue(lrc.timed)
        assertEquals(-1, lrc.index(1049))
        assertEquals(0, lrc.index(1050))
        assertEquals("hello\n你好", lrc.lines.first().text)
        assertEquals(1, lrc.index(2000))
        assertEquals(2, lrc.index(10000))
        assertEquals("山川", lrc.lines[1].text)
        assertEquals(1150L, Lyrics.parse("[00:01.1]风\n[offset:-50]").lines.single().milliseconds)
        assertFalse(Lyrics.parse("第一句\n第二句").timed)
        assertEquals(0, Lyrics.parse("").lines.size)
    }
}
