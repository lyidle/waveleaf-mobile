package app.waveleaf.mobile

import android.content.Context
import androidx.core.content.edit
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Player
import app.waveleaf.mobile.core.Queue
import app.waveleaf.mobile.core.Song

internal const val SESSION = "playback"

internal fun saveProgress(context: Context, player: Player) {
    val id = player.currentMediaItem?.mediaId ?: return
    context.getSharedPreferences(SESSION, Context.MODE_PRIVATE).edit {
        putString("song", id)
        putLong("position", player.currentPosition.coerceAtLeast(0))
    }
}

internal fun Song.item() =
    MediaItem.Builder()
        .setMediaId(id)
        .setUri(id)
        .setMediaMetadata(
            MediaMetadata.Builder().setTitle(title).setArtist(artist).setAlbumTitle(album).build()
        )
        .build()

/** Keep the mini player and its queue usable without creating an audio service at startup. */
internal class PausedQueue(context: Context) {
    private val preferences = context.getSharedPreferences(SESSION, Context.MODE_PRIVATE)
    private val queue = Queue()
    private val tracks = mutableMapOf<String, Song>()
    var position = 0L
        private set

    val current
        get() = queue.current

    val duration
        get() = tracks[current]?.duration ?: 0

    val ids
        get() = queue.ids()

    fun load(index: Map<String, Song>) {
        val keys =
            preferences.getString("queue", "").orEmpty().split('\n').filter(index::containsKey)
        if (keys.isEmpty()) return
        keys.forEach { tracks[it] = index.getValue(it) }
        val id = preferences.getString("song", null)
        queue.replace(keys, keys.find { it == id } ?: keys.first())
        if (current == id) position = preferences.getLong("position", 0).coerceAtLeast(0)
    }

    fun applyTo(player: Player) {
        if (current.isEmpty() || player.mediaItemCount > 0) return
        val keys = ids
        player.setMediaItems(
            keys.map { tracks.getValue(it).item() },
            keys.indexOf(current),
            position,
        )
    }

    fun enqueue(song: Song, next: Boolean) {
        tracks[song.id] = song
        if (next) queue.insertNext(song.id) else queue.append(song.id)
        store()
    }

    fun append(songs: List<Song>) {
        songs.associateByTo(tracks, Song::id)
        queue.appendAll(songs.map { it.id })
        store()
    }

    fun remove(id: String) {
        if (current == id) position = 0L
        tracks.remove(id)
        queue.remove(id)
        store()
    }

    fun seek(ms: Long) {
        position = ms
        preferences.edit { putLong("position", position) }
    }

    private fun store() {
        preferences.edit {
            putString("song", current)
            putLong("position", position)
            putString("queue", ids.joinToString("\n"))
        }
    }
}

// Only replace the ranges on either side of the playing item. Restarting
// the current source would lose its buffers and interrupt playback.
internal fun Player.appendTracks(tracks: List<Song>) {
    val picked = tracks.mapTo(hashSetOf(), Song::id)
    val cursor = currentMediaItemIndex
    val extras = tracks.map(Song::item)
    if (mediaItemCount == 0) {
        addMediaItems(extras)
        return
    }
    fun retained(start: Int, end: Int) =
        (start until end).map(::getMediaItemAt).filterNot { it.mediaId in picked }
    val before = retained(0, cursor)
    val after = retained(cursor + 1, mediaItemCount)
    if (after.size == mediaItemCount - cursor - 1) addMediaItems(extras)
    else replaceMediaItems(cursor + 1, mediaItemCount, after + extras)
    if (before.size < cursor) replaceMediaItems(0, cursor, before)
}
