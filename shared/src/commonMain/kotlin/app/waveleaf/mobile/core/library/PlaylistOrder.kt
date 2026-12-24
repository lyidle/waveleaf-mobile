package app.waveleaf.mobile.core

object PlaylistOrder {
    fun append(current: List<String>, incoming: List<String>): List<String> {
        val seen = current.toMutableSet()
        return current + incoming.filter { it.isNotBlank() && seen.add(it) }
    }

    fun move(current: List<String>, id: String, delta: Int): List<String> {
        val index = current.indexOf(id)
        if (index < 0 || delta !in listOf(-1, 1) || index + delta !in current.indices)
            return current
        return current.toMutableList().apply { add(index + delta, removeAt(index)) }
    }
}
