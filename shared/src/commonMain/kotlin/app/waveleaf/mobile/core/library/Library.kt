package app.waveleaf.mobile.core

data class Song(
    val id: String,
    val title: String,
    val artist: String,
    val album: String,
    val duration: Long,
    val favorite: Boolean,
)

object Music {
    fun clock(milliseconds: Long): String {
        val seconds = milliseconds.coerceAtLeast(0) / 1000
        return (seconds / 60).toString() + ":" + (seconds % 60).toString().padStart(2, '0')
    }

    fun select(songs: List<Song>, query: String, scope: String, group: String): List<Song> {
        val terms = query.trim().split(' ').filter(String::isNotEmpty)
        if (terms.isEmpty() && scope != "favorites" && group.isBlank()) return songs
        return songs.filter { song ->
            when (scope) {
                "favorites" -> song.favorite
                "artist" -> group.isBlank() || song.artist == group
                "album" -> group.isBlank() || song.album == group
                else -> true
            } &&
                terms.all { term ->
                    song.title.contains(term, true) ||
                        song.artist.contains(term, true) ||
                        song.album.contains(term, true)
                }
        }
    }

    fun group(songs: List<Song>, byArtist: Boolean): List<String> =
        songs.map { if (byArtist) it.artist else it.album }.distinct().sortedBy { it.lowercase() }

    fun queue(songs: List<Song>) = songs.map { it.id }.filter { it.isNotBlank() }.distinct()
}
