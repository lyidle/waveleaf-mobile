package app.waveleaf.mobile

import android.app.Application
import android.content.Context
import android.net.Uri
import androidx.compose.runtime.*
import androidx.core.content.edit
import androidx.lifecycle.*
import app.waveleaf.mobile.core.*
import app.waveleaf.mobile.data.*
import app.waveleaf.mobile.library.PlaylistManager
import app.waveleaf.mobile.library.initialFor
import kotlinx.coroutines.*
import kotlinx.coroutines.sync.withLock

enum class Page {
    Library,
    Player,
    Settings,
    Plugins,
    License,
}

class MusicModel(app: Application) : AndroidViewModel(app) {
    private val db = MusicDb(app)
    private val importer = Importer(app, db)
    private val resolver = app.contentResolver
    private val preferences = app.getSharedPreferences("lyrics", Context.MODE_PRIVATE)
    val transport = Transport(app) { message = it }
    internal var titles by mutableStateOf(TitleIndex(emptyList()))
        private set

    val songs
        get() = titles.rows

    var byId by mutableStateOf<Map<String, Song>>(emptyMap())
        private set

    var page by mutableStateOf(Page.Library)
    var message by mutableStateOf<String?>(null)
    var loading by mutableStateOf(true)
        private set

    var lyricColor by mutableStateOf(preferences.getString("palette", "").orEmpty())
        private set

    var lyrics by mutableStateOf(Lyrics.parse(""))
        private set

    var lyricTarget: String? = null
    private var lyricsVisible by mutableStateOf(false)
    private var readJob: Job? = null
    private var refreshJob: Job? = null
    private val changes = kotlinx.coroutines.sync.Mutex()
    val now
        get() = byId[transport.current]

    internal val lists = PlaylistManager(db, viewModelScope, changes) { message = it }
    private var historyJob: Job? = null
    var folders by mutableStateOf<List<MusicFolder>>(emptyList())
        private set

    suspend fun statistics(period: app.waveleaf.mobile.data.Period) =
        withContext(Dispatchers.IO) { db.statistics(period) }

    var history by mutableStateOf<List<Played>>(emptyList())
        private set

    var exporting by mutableStateOf(false)
        private set

    private fun readHistory() {
        historyJob?.cancel()
        historyJob = viewModelScope.launch {
            try {
                history = withContext(Dispatchers.IO) { db.history() }
            } catch (e: CancellationException) {
                throw e
            } catch (_: Exception) {
                message = "无法读取最近播放"
            }
        }
    }

    fun archive(uri: Uri) {
        if (exporting) return
        exporting = true
        viewModelScope.launch {
            try {
                withContext(Dispatchers.IO) {
                    requireNotNull(resolver.openOutputStream(uri, "wt")).use {
                        db.exportLibrary(it)
                    }
                }
                message = "已导出歌单、收藏和歌词"
            } catch (e: CancellationException) {
                throw e
            } catch (_: Exception) {
                message = "无法导出，请检查空间和文件权限"
            } finally {
                exporting = false
            }
        }
    }

    init {
        // Release the library only after background reads and writes complete.
        viewModelScope.coroutineContext.job.invokeOnCompletion { db.close() }
        viewModelScope.launch { Listening.version.collect { readHistory() } }
        lists.refresh()
        refresh(true)
        viewModelScope.launch {
            snapshotFlow { if (lyricsVisible) transport.current else "" }
                .collect { id -> loadLyrics(id) }
        }
    }

    private fun refresh(restore: Boolean = false) {
        refreshJob?.cancel()
        refreshJob = viewModelScope.launch {
            try {
                val loaded =
                    withContext(Dispatchers.IO) {
                        val rows = db.all()
                        Triple(
                            TitleIndex.group(rows, ::initialFor),
                            rows.associateBy(Song::id),
                            db.folders(),
                        )
                    }
                titles = loaded.first
                byId = loaded.second
                folders = loaded.third
                if (restore) transport.restore(byId)
                if (page == Page.Player && now == null) page = Page.Library
            } catch (e: CancellationException) {
                throw e
            } catch (_: Exception) {
                message = "无法读取音乐库"
            } finally {
                if (isActive) loading = false
            }
        }
    }

    fun files(uris: List<Uri>) {
        if (uris.isNotEmpty()) add { importer.files(uris) }
    }

    fun folder(uri: Uri) = add { importer.folder(uri) }

    private fun add(action: suspend () -> String) {
        if (loading) return
        loading = true
        viewModelScope.launch {
            try {
                message = changes.withLock { withContext(Dispatchers.IO) { action() } }
            } catch (e: CancellationException) {
                throw e
            } catch (_: Exception) {
                message = "读取失败，请检查文件访问权限"
            } finally {
                if (isActive) refresh()
            }
        }
    }

    fun favorite(song: Song) = modify { db.toggle(song) }

    fun remove(song: Song) =
        modify({
            transport.remove(song.id)
            lists.refresh()
            readHistory()
        }) {
            importer.remove(song)
        }

    private fun modify(after: () -> Unit = {}, action: () -> Unit) {
        viewModelScope.launch {
            try {
                changes.withLock {
                    withContext(Dispatchers.IO) { action() }
                    after()
                }
                refresh()
            } catch (e: CancellationException) {
                throw e
            } catch (_: Exception) {
                message = "修改未保存"
            }
        }
    }

    fun palette(content: String) {
        preferences.edit { putString("palette", content) }
        lyricColor = content
        message = if (content.isEmpty()) "已恢复默认配色" else "已应用歌词配色"
    }

    fun showLyrics(visible: Boolean) {
        lyricsVisible = visible
    }

    private fun loadLyrics(id: String) {
        readJob?.cancel()
        lyrics = Lyrics.parse("")
        if (id.isEmpty()) return
        readJob = viewModelScope.launch {
            try {
                lyrics = withContext(Dispatchers.Default) { Lyrics.parse(db.lyrics(id)) }
            } catch (e: CancellationException) {
                throw e
            } catch (_: Exception) {
                message = "歌词读取失败"
            }
        }
    }

    fun importLyrics(uri: Uri?) {
        val id = lyricTarget ?: return
        lyricTarget = null
        if (uri == null) return
        viewModelScope.launch {
            try {
                withContext(Dispatchers.IO) {
                    val text = resolver.readTextFile(uri, LYRIC_LIMIT)
                    require(Lyrics.parse(text).lines.isNotEmpty())
                    db.setLyrics(id, text)
                }
                if (lyricsVisible && transport.current == id) loadLyrics(id)
                message = "歌词已关联到所选歌曲"
            } catch (e: CancellationException) {
                throw e
            } catch (_: Exception) {
                message = "请选择不超过 512 KiB 的 UTF-8 歌词文件"
            }
        }
    }

    override fun onCleared() {
        transport.release()
        Covers.trim()
    }
}
