package app.waveleaf.mobile.bridge

import kotlin.test.*

class PortalTest {
    private val portal = Portal()

    private fun run(op: String, a: String = "", b: String = "", n: Long = 0) =
        portal.request(op, a, b, n)

    @Test
    fun productionCatalogCanBeInstalledAndApplied() {
        val raw =
            checkNotNull(javaClass.getResourceAsStream("/catalog.tsv")).bufferedReader().use {
                it.readText()
            }
        assertEquals("1", run("load", raw))
        val plugins = run("list").lines()
        assertTrue(plugins.isNotEmpty())
        assertEquals(raw.lineSequence().count { it.isNotBlank() } - 1, plugins.size)
        for (item in plugins) {
            val cells = item.split('\t')
            assertEquals(11, cells.size)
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
