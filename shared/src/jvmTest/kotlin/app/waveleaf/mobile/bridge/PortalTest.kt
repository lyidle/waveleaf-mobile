package app.waveleaf.mobile.bridge

import kotlin.test.*

class PortalTest {
    private val portal = Portal()

    private fun run(op: String, a: String = "", b: String = "", n: Long = 0) =
        portal.request(op, a, b, n)

    private fun bundled() =
        checkNotNull(javaClass.getResourceAsStream("/catalog.tsv")).bufferedReader().use {
            it.readText()
        }

    @Test
    fun productionCatalogCanBeInstalledAndApplied() {
        val raw = bundled()
        assertEquals("1", run("load", raw))
        val plugins = run("list").lines()
        assertTrue(plugins.isNotEmpty())
        assertEquals(raw.lineSequence().count { it.isNotBlank() } - 1, plugins.size)
        for (item in plugins) {
            val cells = item.split('\t')
            assertEquals(12, cells.size)
            val id = cells.first()
            assertEquals("1", run("subscribe", id))
            assertEquals("", run("apply", id))
            assertEquals("1", run("toggle", id))
            val result = run("apply", id, "2026-12-23 18:30")
            assertTrue(result.isNotEmpty())
            assertEquals(8, result.split(',').size)
        }
        val saved = run("snapshot")
        val copy = Portal()
        assertEquals("1", copy.request("restore", saved, "", 0))
        assertEquals(saved, copy.request("snapshot", "", "", 0))
    }

    @Test
    fun localCopyConflictsOnlyInDiscovery() {
        val catalog = bundled().lineSequence().take(2).joinToString("\n")
        val id = catalog.substringAfter('\n').substringBefore('\t')
        fun flags(tab: Long) = run("list", n = tab).split('\t').drop(8)

        assertEquals("1", run("load", catalog))
        assertEquals("1", run("subscribe", id))
        assertEquals("1", run("toggle", id))
        val saved = run("snapshot")
        assertEquals("1", run("load", catalog, n = 1))
        assertEquals(listOf("0", "0", "0", "1"), flags(0))
        assertEquals(listOf("1", "1", "0", "0"), flags(1))
        assertEquals("0", run("subscribe", id))
        assertEquals(saved, run("snapshot"))
        assertTrue(run("apply", id, "2026-12-23 18:30").isNotEmpty())
        assertEquals("1", run("remove", id))
        assertEquals(listOf("0", "0", "0", "0"), flags(0))
        assertEquals("1", run("subscribe", id))
        assertEquals(listOf("1", "0", "0", "0"), flags(0))
        assertEquals("1", run("load", catalog))
        assertEquals(listOf("0", "0", "0", "1"), flags(0))
        assertEquals(listOf("1", "0", "0", "0"), flags(1))
    }

    @Test
    fun batchAppendKeepsTheCurrentTrackAndSkipsRepeatedIds() {
        assertEquals("1", run("queue", "甲\n乙\n丙\n丁", "乙"))
        assertEquals("乙\n丁\n甲\n丙", run("append", "甲\n丙\n乙\n甲"))
        assertEquals("丁", run("next", n = 1))
        assertEquals("甲", run("next", n = 1))
        assertEquals("丙", run("next", n = 1))
    }

    @Test
    fun bridgeRoundTrip() {
        assertEquals("900\t声%09音%0A译文", run("lyrics", "[offset:100]\n[00:01]声\t音\n[00:01]译文"))
        assertEquals("-1", run("index", n = 899))
        assertEquals("0", run("index", n = 900))
        assertEquals("1", run("queue", "甲\n乙\n丙", "甲"))
        assertEquals("甲\n丙\n乙", run("later", "丙"))
        assertEquals("丙", run("next", n = 1))
        assertEquals("乙", run("drop", "丙"))
    }
}
