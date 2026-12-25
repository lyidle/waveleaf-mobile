package app.waveleaf.mobile.bridge

import app.waveleaf.mobile.core.*

internal class Product {
    private val queue = Queue()
    private var lyrics = Lyrics.parse("")

    fun apply(item: Plugin, now: String): String = item.content

    fun request(op: String, a: String, b: String, n: Long): String =
        when (op) {
            "clock" -> Music.clock(n)
            "lyrics" -> {
                lyrics = Lyrics.parse(a)
                lyrics.lines.joinToString("\n") {
                    it.milliseconds.toString() + "\t" + it.text.cell()
                }
            }
            "index" -> lyrics.index(n).toString()
            "mode" -> queue.setMode(a).flag()
            "queue" -> queue.replace(a.split('\n'), b).flag()
            "select" -> queue.select(a).flag()
            "next" -> queue.advance(n != 0L, a == "ended").orEmpty()
            "later", "append" -> {
                if (op == "later") queue.insertNext(a) else queue.appendAll(a.split('\n'))
                queue.ids().joinToString("\n")
            }
            "drop" -> {
                queue.remove(a)
                queue.current
            }
            else -> error("Unknown operation")
        }
}
