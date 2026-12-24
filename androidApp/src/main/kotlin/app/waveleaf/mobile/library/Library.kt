package app.waveleaf.mobile.library

import androidx.activity.compose.*
import androidx.activity.result.contract.ActivityResultContracts.*
import androidx.compose.animation.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.*
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.*
import app.waveleaf.mobile.core.*
import app.waveleaf.mobile.playback.*
import app.waveleaf.mobile.ui.*
import kotlinx.coroutines.*

@Composable
fun Library(vm: MusicModel) {
    var selected by rememberSaveable { mutableStateOf(Section.Songs) }
    var group by rememberSaveable { mutableStateOf("") }
    var search by rememberSaveable { mutableStateOf(false) }
    var query by rememberSaveable { mutableStateOf("") }
    var sheet by remember { mutableStateOf<LibrarySheet?>(null) }
    val files = rememberLauncherForActivityResult(OpenMultipleDocuments(), vm::files)
    val directory = rememberLauncherForActivityResult(OpenDocumentTree()) { it?.let(vm::folder) }
    val exporter =
        rememberLauncherForActivityResult(CreateDocument("application/zip")) {
            it?.let(vm::archive)
        }
    fun open(section: Section, key: String = "") {
        selected = section
        group = key
        search = false
        query = ""
    }
    val current =
        if (selected == Section.Playlists) vm.lists.entries.firstOrNull { it.id == group } else null
    val folder =
        if (selected == Section.Folders) vm.folders.firstOrNull { it.key == group } else null
    val detailTitle =
        when (selected) {
            Section.Playlists -> current?.name ?: "歌单"
            Section.Folders -> folder?.title ?: "文件夹"
            else -> group
        }
    BackHandler(search || group.isNotEmpty() || selected != Section.Songs) {
        when {
            search -> {
                search = false
                query = ""
            }
            group.isNotEmpty() -> open(selected)
            else -> open(Section.Songs)
        }
    }
    Box(Modifier.fillMaxSize()) {
        Column {
            val buttons: @Composable RowScope.() -> Unit = {
                Action(if (search) Symbol.Close else Symbol.Search, if (search) "取消搜索" else "搜索") {
                    search = !search
                    if (!search) query = ""
                }
                if (current != null)
                    Action(Symbol.Add, "添加歌曲") { sheet = LibrarySheet.Choose(current) }
                else Action(Symbol.Add, "添加音乐", !vm.loading) { sheet = LibrarySheet.Import }
                if (group.isEmpty()) Action(Symbol.Settings, "设置") { vm.page = Page.Settings }
            }
            if (group.isEmpty())
                LibraryHeading("音乐库", "浏览音乐分类", { sheet = LibrarySheet.Browse }, buttons)
            else TitleBar(detailTitle, { open(selected) }, buttons)
            AnimatedVisibility(search) {
                Box(Modifier.padding(start = 16.dp, end = 16.dp, bottom = 6.dp)) {
                    FilterField(
                        query,
                        when {
                            group.isNotEmpty() -> "搜索歌曲、专辑或歌手"
                            selected == Section.Playlists -> "搜索歌单"
                            selected == Section.Folders -> "搜索文件夹"
                            else -> "搜索歌曲、专辑或歌手"
                        },
                    ) {
                        query = it.take(160)
                    }
                }
            }
            if (group.isEmpty()) Sections(selected) { open(it) }
            if (vm.loading || vm.exporting) LinearProgressIndicator(Modifier.fillMaxWidth())
            AnimatedContent(selected to group, Modifier.weight(1f), label = "音乐分类") { (tab, key) ->
                val list =
                    if (tab == Section.Playlists) vm.lists.entries.find { it.id == key } else null
                if (tab == Section.Folders && key.isEmpty()) {
                    FolderList(vm.folders, query, { if (!vm.loading) directory.launch(null) }) {
                        open(tab, it)
                    }
                } else if (tab == Section.Playlists && key.isEmpty()) {
                    Playlists(
                        vm.lists.entries,
                        query,
                        { sheet = LibrarySheet.Name(null) },
                        { open(tab, it.id) },
                        { sheet = LibrarySheet.Name(it) },
                        { sheet = LibrarySheet.Delete(it) },
                    )
                } else {
                    val source =
                        remember(vm.songs, vm.history, list, tab, key, vm.folders) {
                            when (tab) {
                                Section.Folders ->
                                    vm.folders
                                        .firstOrNull { it.key == key }
                                        ?.ids
                                        .orEmpty()
                                        .mapNotNull { vm.byId[it] }
                                Section.Recent -> vm.history.mapNotNull { vm.byId[it.id] }
                                Section.Playlists -> list?.ids.orEmpty().mapNotNull { vm.byId[it] }
                                else -> vm.songs
                            }
                        }
                    val scope =
                        when (tab) {
                            Section.Favorites -> "favorites"
                            Section.Albums -> "album"
                            Section.Artists -> "artist"
                            else -> "all"
                        }
                    val rows =
                        selectedSongs(
                            source,
                            query,
                            scope,
                            if (tab == Section.Artists || tab == Section.Albums) key else "",
                        )
                    when {
                        rows == null || rows.isEmpty() && vm.loading ->
                            Spacer(Modifier.fillMaxSize())
                        rows.isEmpty() ->
                            EmptyLibrary(tab, query, vm.songs.isEmpty(), list != null) {
                                when {
                                    query.isNotEmpty() -> query = ""
                                    vm.songs.isEmpty() -> sheet = LibrarySheet.Import
                                    list != null -> sheet = LibrarySheet.Choose(list)
                                    else -> open(Section.Songs)
                                }
                            }
                        key.isBlank() && tab in listOf(Section.Albums, Section.Artists) ->
                            CollectionGrid(rows, tab == Section.Artists) { open(tab, it) }
                        else ->
                            TrackList(
                                vm,
                                tab,
                                rows,
                                list,
                                add = { sheet = LibrarySheet.Add(it) },
                                remove = { sheet = LibrarySheet.Remove(it) },
                                related = { sheet = LibrarySheet.Related(it) },
                                pick = { sheet = LibrarySheet.Choose(it) },
                            )
                    }
                }
            }
        }
        val song = vm.now
        if (song != null)
            Box(
                Modifier.align(Alignment.BottomCenter)
                    .background(
                        androidx.compose.ui.graphics.Brush.verticalGradient(
                            listOf(
                                androidx.compose.ui.graphics.Color.Transparent,
                                MaterialTheme.colorScheme.background,
                            )
                        )
                    )
            ) {
                MiniPlayer(song, vm) { sheet = LibrarySheet.Queue }
            }
    }
    sheet?.let { active ->
        LibraryDialogs(
            vm,
            active,
            selected,
            group,
            { sheet = it },
            { open(it) },
            pickSongs = { files.launch(arrayOf("audio/*")) },
            pickFolder = { directory.launch(null) },
            export = { exporter.launch("听澜音乐库.zip") },
        )
    }
}

@Composable
internal fun selectedSongs(
    songs: List<Song>,
    query: String,
    scope: String,
    group: String,
): List<Song>? {
    if (query.isBlank() && scope != "favorites" && group.isBlank()) return songs
    var results by remember(songs, scope, group) { mutableStateOf<List<Song>?>(null) }
    LaunchedEffect(songs, query, scope, group) {
        if (query.isNotBlank()) delay(110)
        results = withContext(Dispatchers.Default) { Music.select(songs, query, scope, group) }
    }
    return results
}
