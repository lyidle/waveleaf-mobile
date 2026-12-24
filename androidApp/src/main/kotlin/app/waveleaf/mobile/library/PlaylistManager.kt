package app.waveleaf.mobile.library

import androidx.compose.runtime.*
import app.waveleaf.mobile.core.*
import app.waveleaf.mobile.data.*
import kotlinx.coroutines.*
import kotlinx.coroutines.sync.*

internal class PlaylistManager(
    private val db: MusicDb,
    private val scope: CoroutineScope,
    private val changes: Mutex,
    private val notify: (String) -> Unit,
) {
    private var libraryJob: Job? = null
    var entries by mutableStateOf<List<Playlist>>(emptyList())
        private set

    fun refresh() {
        libraryJob?.cancel()
        libraryJob = scope.launch {
            try {
                entries = withContext(Dispatchers.IO) { db.playlists() }
            } catch (e: CancellationException) {
                throw e
            } catch (_: Exception) {
                notify("无法读取歌单")
            }
        }
    }

    fun createList(title: String, ids: List<String>) = editLists {
        db.savePlaylist(null, title, ids)
        if (ids.isEmpty()) "已创建歌单" else "已创建歌单并添加歌曲"
    }

    fun renameList(id: String, value: String) = editLists {
        db.savePlaylist(id, value, emptyList())
        "已重命名"
    }

    fun deleteList(id: String) = editLists {
        db.deletePlaylist(id)
        "歌单已删除，音乐已保留"
    }

    fun append(id: String, ids: List<String>) = editLists {
        val n = db.editList(id) { PlaylistOrder.append(it, ids) }
        if (n == 0) "歌曲已在歌单中" else "已加入 $n 首歌曲"
    }

    fun detach(id: String, song: Song) = editLists {
        db.editList(id) { it - song.id }
        "已从歌单移除"
    }

    fun reorder(id: String, song: Song, delta: Int) = editLists {
        db.editList(id) { PlaylistOrder.move(it, song.id, delta) }
        null
    }

    private fun editLists(block: () -> String?) {
        scope.launch {
            try {
                val status = changes.withLock { withContext(Dispatchers.IO) { block() } }
                refresh()
                if (status != null) notify(status)
            } catch (e: CancellationException) {
                throw e
            } catch (_: android.database.sqlite.SQLiteConstraintException) {
                notify("名称重复或曲目已变更")
            } catch (_: Exception) {
                notify("无法更新歌单")
            }
        }
    }
}
