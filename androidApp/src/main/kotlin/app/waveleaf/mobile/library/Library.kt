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
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.*
import app.waveleaf.mobile.core.*
import app.waveleaf.mobile.playback.*
import app.waveleaf.mobile.ui.*
import kotlinx.coroutines.*

private val scopes = listOf("all", "album", "artist", "favorites")

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Library(vm: MusicModel) {
    var selected by rememberSaveable { mutableIntStateOf(0) }
    var search by rememberSaveable { mutableStateOf(false) }
    var query by rememberSaveable { mutableStateOf("") }
    var group by rememberSaveable { mutableStateOf("") }
    var importing by remember { mutableStateOf(false) }
    var queue by remember { mutableStateOf(false) }
    var remove by remember { mutableStateOf<Song?>(null) }
    var related by remember { mutableStateOf<Pair<String, String>?>(null) }
    val files = rememberLauncherForActivityResult(OpenMultipleDocuments(), vm::files)
    val directory = rememberLauncherForActivityResult(OpenDocumentTree()) { it?.let(vm::folder) }
    BackHandler(search || group.isNotEmpty()) {
        if (search) {
            search = false
            query = ""
        } else group = ""
    }
    Column(Modifier.fillMaxSize()) {
        TitleBar(group.ifBlank { "听澜" }, if (group.isBlank()) null else { -> group = "" }) {
            Action(if (search) Symbol.Close else Symbol.Search, if (search) "关闭搜索" else "搜索") {
                search = !search
                if (!search) query = ""
            }
            Action(Symbol.Add, "添加音乐", !vm.loading) { importing = true }
            Action(Symbol.Settings, "设置") { vm.page = Page.Settings }
        }
        Column(Modifier.padding(horizontal = 18.dp, vertical = 6.dp)) {
            Segments(listOf("歌曲", "专辑", "歌手", "收藏"), selected) {
                selected = it
                group = ""
            }
            AnimatedVisibility(search) {
                Column(Modifier.padding(top = 12.dp)) {
                    FilterField(query, "搜索歌曲、专辑或歌手") { query = it }
                }
            }
        }
        AnimatedVisibility(vm.loading) { LinearProgressIndicator(Modifier.fillMaxWidth()) }
        AnimatedContent(selected to group, Modifier.weight(1f), label = "音乐库") { (tab, key) ->
            val position = rememberLazyListState()
            val rows = selectedSongs(vm.songs, query, scopes[tab], key)
            if (rows == null) {
                Spacer(Modifier.fillMaxSize())
            } else if (rows.isEmpty() && !vm.loading) {
                if (vm.songs.isEmpty())
                    EmptyState(Symbol.Music, "把喜欢的音乐放进来", "选择歌曲或文件夹，音频保留在原位置。", "添加音乐") {
                        importing = true
                    }
                else
                    EmptyState(
                        Symbol.Music,
                        if (tab == 3 && query.isBlank()) "暂无收藏" else "没有匹配的歌曲",
                        "回到歌曲列表，试试其他音乐。",
                        "查看歌曲",
                    ) {
                        selected = 0
                        query = ""
                        group = ""
                    }
            } else if (tab in 1..2 && key.isBlank()) {
                GroupList(rows, tab == 2, position) { group = it }
            } else {
                LazyColumn(
                    state = position,
                    contentPadding = PaddingValues(14.dp, 8.dp),
                    verticalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    items(rows, key = Song::id) { song ->
                        SongRow(
                            song,
                            vm.transport.current == song.id,
                            play = { vm.transport.start(rows, song) },
                            next = { vm.transport.queueNext(song) },
                            favorite = { vm.favorite(song) },
                            remove = { remove = song },
                            related = { related = it },
                        )
                    }
                }
            }
        }
        val song = vm.now
        if (song != null) MiniPlayer(song, vm) { queue = true }
    }
    if (importing)
        ModalBottomSheet(onDismissRequest = { importing = false }) {
            Column(Modifier.padding(start = 20.dp, end = 20.dp, bottom = 22.dp)) {
                Text(
                    "添加音乐",
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.Bold,
                )
                ListItem(
                    headlineContent = { Text("选择歌曲") },
                    supportingContent = { Secondary("可一次选择多首音频") },
                    leadingContent = { Mark(Symbol.Music) },
                    modifier =
                        Modifier.clickable {
                            importing = false
                            files.launch(arrayOf("audio/*"))
                        },
                )
                ListItem(
                    headlineContent = { Text("选择文件夹") },
                    supportingContent = { Secondary("包括子文件夹与同名 LRC 歌词") },
                    leadingContent = { Mark(Symbol.Import) },
                    modifier =
                        Modifier.clickable {
                            importing = false
                            directory.launch(null)
                        },
                )
            }
        }
    if (queue) QueueSheet(vm) { queue = false }
    related?.let { (scope, value) ->
        val results = selectedSongs(vm.songs, "", scope, value).orEmpty()
        ModalBottomSheet(onDismissRequest = { related = null }) {
            Text(
                value,
                Modifier.padding(horizontal = 22.dp),
                style = MaterialTheme.typography.titleLarge,
            )
            LazyColumn(Modifier.fillMaxWidth(), contentPadding = PaddingValues(12.dp)) {
                items(results, key = Song::id) { song ->
                    BasicSong(
                        song,
                        vm.transport.current == song.id,
                        {
                            vm.transport.start(results, song)
                            related = null
                        },
                    )
                }
            }
        }
    }
    remove?.let { item ->
        AlertDialog(
            onDismissRequest = { remove = null },
            title = { Text("从音乐库移除？") },
            text = { Text("「" + item.title + "」的原音频文件将保留。") },
            confirmButton = {
                TextButton({
                    vm.remove(item)
                    remove = null
                }) {
                    Text("移除")
                }
            },
            dismissButton = { TextButton({ remove = null }) { Text("取消") } },
        )
    }
}

@Composable
private fun selectedSongs(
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

@Composable
private fun GroupList(
    rows: List<Song>,
    artists: Boolean,
    position: LazyListState,
    open: (String) -> Unit,
) {
    val groups =
        remember(rows, artists) {
            rows
                .groupBy { if (artists) it.artist else it.album }
                .entries
                .sortedBy { it.key.lowercase() }
        }
    LazyColumn(
        state = position,
        contentPadding = PaddingValues(14.dp, 8.dp),
        verticalArrangement = Arrangement.spacedBy(6.dp),
    ) {
        items(groups, key = { it.key }) { item ->
            Surface(onClick = { open(item.key) }, shape = MaterialTheme.shapes.large) {
                Row(
                    Modifier.fillMaxWidth().padding(12.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    Cover(item.value.first().id, Modifier.size(58.dp))
                    Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Text(
                            item.key,
                            fontWeight = FontWeight.SemiBold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                        )
                        Secondary(item.value.size.toString() + " 首")
                    }
                }
            }
        }
    }
}
