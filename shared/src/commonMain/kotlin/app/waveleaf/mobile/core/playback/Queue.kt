package app.waveleaf.mobile.core

/** Queue changes are independent of the current search results and library filters. */
class Queue {
    private var keys = listOf<String>()
    private val played = mutableListOf<String>()
    private var upcoming = mutableListOf<String>()
    var current: String = ""
        private set

    var mode = "order"
        private set

    fun ids() = keys.toList()

    fun setMode(value: String): Boolean {
        if (value !in listOf("order", "loop", "one", "shuffle")) return false
        mode = value
        reset()
        return true
    }

    fun replace(ids: List<String>, start: String): Boolean {
        if (start.isBlank() || start !in ids) return false
        keys = ids.filter(String::isNotBlank).distinct()
        current = start
        reset()
        return true
    }

    /** A tap in the drawer changes the cursor, not the shuffled run. */
    fun select(id: String): Boolean {
        if (id !in keys) return false
        if (mode == "shuffle" && current != id) {
            if (played.size >= keys.size) played.removeAt(0)
            played.add(current)
            upcoming.removeAll { it == id }
        }
        current = id
        return true
    }

    fun append(id: String) = appendAll(listOf(id))

    /** Keep the active item, preserve the library order of the selection. */
    fun appendAll(ids: List<String>) {
        val tail = ids.filterTo(linkedSetOf()) { it.isNotBlank() && it != current }
        if (tail.isEmpty()) return
        keys = keys.filterNot { it in tail } + tail
        if (current.isEmpty()) current = keys.first()
        if (mode == "shuffle") {
            upcoming.removeAll { it in tail }
            upcoming.addAll(tail.filterNot { it == current })
        }
    }

    fun insertNext(id: String) {
        if (id.isBlank() || id == current) return
        val next = keys.filterNot { it == id }.toMutableList()
        next.add(next.indexOf(current) + 1, id)
        keys = next
        if (current.isEmpty()) current = id
        if (mode == "shuffle" && id != current) {
            upcoming.removeAll { it == id }
            upcoming.add(0, id)
        }
    }

    fun remove(id: String) {
        val at = keys.indexOf(id)
        if (at < 0) return
        keys = keys.filterNot { it == id }
        played.removeAll { it == id }
        upcoming.removeAll { it == id }
        if (id == current) {
            current =
                if (mode == "shuffle" && upcoming.isNotEmpty()) upcoming.removeAt(0)
                else keys.getOrNull(at) ?: keys.firstOrNull().orEmpty()
        }
    }

    fun advance(forward: Boolean, ended: Boolean): String? {
        if (keys.isEmpty()) return null
        if (ended && mode == "one") return current
        val next =
            if (mode == "shuffle") {
                if (!forward && played.isNotEmpty()) {
                    upcoming.add(0, current)
                    played.removeAt(played.lastIndex)
                } else {
                    if (upcoming.isEmpty()) refill()
                    if (played.size >= keys.size) played.removeAt(0)
                    played.add(current)
                    if (upcoming.isEmpty()) current else upcoming.removeAt(0)
                }
            } else {
                val k = keys.indexOf(current) + if (forward) 1 else -1
                if (k >= keys.size && mode == "order" && ended) return null
                keys[(k + keys.size) % keys.size]
            }
        current = next
        return current
    }

    private fun refill() {
        upcoming = keys.filterNot { it == current }.shuffled().toMutableList()
    }

    private fun reset() {
        played.clear()
        upcoming.clear()
        if (mode == "shuffle") refill()
    }
}
