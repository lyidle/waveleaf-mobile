package app.waveleaf.mobile.library

import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.*
import app.waveleaf.mobile.core.*
import app.waveleaf.mobile.data.Playlist
import app.waveleaf.mobile.ui.*

@Composable
internal fun PlaylistName(
    vm: MusicModel,
    current: Playlist?,
    ids: List<String>,
    dismiss: () -> Unit,
) {
    CollectionNameDialog(
        if (current == null) "新建歌单" else "重命名歌单",
        current?.name.orEmpty(),
        vm.lists.entries.filter { it.id != current?.id }.map { it.name },
        dismiss,
    ) {
        if (current == null) vm.lists.createList(it, ids) else vm.lists.renameList(current.id, it)
        dismiss()
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun AddToPlaylist(vm: MusicModel, ids: List<String>, dismiss: () -> Unit) {
    var creating by remember { mutableStateOf(false) }
    ModalBottomSheet(
        dismiss,
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true),
    ) {
        val scroll = rememberLazyListState()
        LazyColumn(
            Modifier.fillMaxWidth().edgeScrollbar(scroll),
            state = scroll,
            contentPadding = PaddingValues(start = 14.dp, end = 14.dp, bottom = 28.dp),
        ) {
            item {
                Text(
                    "加入歌单",
                    Modifier.padding(10.dp),
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.Bold,
                )
                TextButton({ creating = true }) {
                    Mark(Symbol.Add)
                    Spacer(Modifier.width(12.dp))
                    Text("新建歌单")
                }
            }
            items(vm.lists.entries, key = { it.id }) { list ->
                ListItem(
                    headlineContent = { Text(list.name) },
                    supportingContent = { Secondary("${list.ids.size} 首") },
                    leadingContent = { PlaylistCover(list) },
                    trailingContent = {
                        if (ids.size == 1 && ids.first() in list.ids)
                            Mark(Symbol.Check, MaterialTheme.colorScheme.primary)
                    },
                    modifier =
                        Modifier.clickable {
                            vm.lists.append(list.id, ids)
                            dismiss()
                        },
                )
            }
        }
    }
    if (creating) PlaylistName(vm, null, ids) { dismiss() }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun SongPicker(vm: MusicModel, list: Playlist, dismiss: () -> Unit) {
    var chosen by remember { mutableStateOf(emptySet<String>()) }
    var term by remember { mutableStateOf("") }
    val existing = remember(list) { list.ids.toSet() }
    val available = remember(vm.songs, existing) { vm.songs.filterNot { it.id in existing } }
    val rows = remember(available, term) { Music.select(available, term, "all", "") }
    ModalBottomSheet(
        dismiss,
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true),
    ) {
        Column(Modifier.fillMaxWidth()) {
            Row(
                Modifier.fillMaxWidth().padding(horizontal = 16.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(
                    "添加歌曲",
                    Modifier.weight(1f),
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.Bold,
                )
                TextButton(
                    {
                        vm.lists.append(list.id, chosen.toList())
                        dismiss()
                    },
                    enabled = chosen.isNotEmpty(),
                ) {
                    Text("加入 (${chosen.size})")
                }
            }
            if (available.isEmpty())
                Secondary(
                    if (vm.songs.isEmpty()) "请先向音乐库添加音乐" else "曲库中的歌曲都已加入",
                    Modifier.padding(vertical = 22.dp, horizontal = 16.dp),
                )
            else {
                Box(Modifier.padding(horizontal = 16.dp)) {
                    FilterField(term, "搜索歌曲、专辑或歌手") { term = it.take(160) }
                }
                val scroll = rememberLazyListState()
                LazyColumn(
                    Modifier.fillMaxWidth().weight(1f, fill = false).edgeScrollbar(scroll),
                    state = scroll,
                    contentPadding = PaddingValues(horizontal = 16.dp, vertical = 12.dp),
                ) {
                    items(rows, key = Song::id) { song ->
                        val selected = song.id in chosen
                        BasicSong(
                            song,
                            false,
                            { chosen = if (selected) chosen - song.id else chosen + song.id },
                        ) {
                            Checkbox(selected, null, Modifier.padding(12.dp))
                        }
                    }
                    if (rows.isEmpty()) item { Secondary("没有匹配的歌曲", Modifier.padding(14.dp)) }
                }
            }
        }
    }
}

@Composable
internal fun DeletePlaylist(
    vm: MusicModel,
    list: Playlist,
    dismiss: () -> Unit,
    deleted: () -> Unit,
) {
    AlertDialog(
        onDismissRequest = dismiss,
        title = { Text("删除歌单？") },
        text = { Text("将删除「${list.name}」。曲库和原始音频文件会保留。") },
        dismissButton = { TextButton(dismiss) { Text("取消") } },
        confirmButton = {
            TextButton({
                vm.lists.deleteList(list.id)
                deleted()
            }) {
                Text("删除歌单", color = MaterialTheme.colorScheme.error)
            }
        },
    )
}
