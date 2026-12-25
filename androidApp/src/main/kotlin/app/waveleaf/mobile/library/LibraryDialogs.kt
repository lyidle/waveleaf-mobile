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

/** One active modal. Replacing it also retires its selection and dismiss callback. */
internal sealed interface LibrarySheet {
    data object Browse : LibrarySheet

    data object Stats : LibrarySheet

    data object Export : LibrarySheet

    data object Import : LibrarySheet

    data class Add(val ids: List<String>) : LibrarySheet

    data class Choose(val list: Playlist) : LibrarySheet

    data class Name(val list: Playlist?) : LibrarySheet

    data class Delete(val list: Playlist) : LibrarySheet

    data class Related(val group: Pair<String, String>) : LibrarySheet

    data class Remove(val track: Song) : LibrarySheet
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun LibraryDialogs(
    vm: MusicModel,
    sheet: LibrarySheet,
    selected: Section,
    group: String,
    change: (LibrarySheet?) -> Unit,
    open: (Section) -> Unit,
    pickSongs: () -> Unit,
    pickFolder: () -> Unit,
    export: () -> Unit,
) {
    val dismiss = { change(null) }
    when (sheet) {
        LibrarySheet.Stats -> StatisticsSheet(vm, dismiss)
        LibrarySheet.Browse ->
            CategorySheet(
                vm,
                selected,
                open,
                { change(LibrarySheet.Export) },
                { change(LibrarySheet.Stats) },
                dismiss,
            )
        LibrarySheet.Export ->
            AlertDialog(
                onDismissRequest = { dismiss() },
                title = { Text("导出音乐库资料") },
                text = { Text("导出歌曲信息、收藏、歌单和已关联的歌词。压缩包不含音频、本机路径或设备权限。") },
                dismissButton = { TextButton({ dismiss() }) { Text("取消") } },
                confirmButton = {
                    TextButton({
                        dismiss()
                        export()
                    }) {
                        Text("选择位置")
                    }
                },
            )

        is LibrarySheet.Add -> AddToPlaylist(vm, sheet.ids, dismiss)
        is LibrarySheet.Choose -> SongPicker(vm, sheet.list, dismiss)
        is LibrarySheet.Name -> PlaylistName(vm, sheet.list, emptyList(), dismiss)
        is LibrarySheet.Delete ->
            DeletePlaylist(vm, sheet.list, dismiss) {
                dismiss()
                if (group == sheet.list.id) open(Section.Playlists)
            }
        LibrarySheet.Import ->
            ModalBottomSheet(onDismissRequest = { dismiss() }) {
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
                                dismiss()
                                pickSongs()
                            },
                    )
                    ListItem(
                        headlineContent = { Text("选择文件夹") },
                        supportingContent = { Secondary("包括子文件夹与同名 LRC 歌词") },
                        leadingContent = { Mark(Symbol.Import) },
                        modifier =
                            Modifier.clickable {
                                dismiss()
                                pickFolder()
                            },
                    )
                }
            }

        is LibrarySheet.Related -> {
            val (scope, value) = sheet.group
            val results = selectedSongs(vm.songs, "", scope, value).orEmpty()
            ModalBottomSheet(onDismissRequest = { dismiss() }) {
                Text(
                    value,
                    Modifier.padding(horizontal = 22.dp),
                    style = MaterialTheme.typography.titleLarge,
                )
                val scroll = rememberLazyListState()
                LazyColumn(
                    Modifier.fillMaxWidth().edgeScrollbar(scroll),
                    state = scroll,
                    contentPadding = PaddingValues(12.dp),
                ) {
                    items(results, key = Song::id) { song ->
                        BasicSong(
                            song,
                            vm.transport.current == song.id,
                            {
                                vm.transport.start(results, song)
                                dismiss()
                            },
                        )
                    }
                }
            }
        }
        is LibrarySheet.Remove -> {
            val item = sheet.track
            AlertDialog(
                onDismissRequest = { dismiss() },
                title = { Text("从音乐库移除？") },
                text = { Text("「" + item.title + "」的原音频文件将保留。") },
                confirmButton = {
                    TextButton({
                        vm.remove(item)
                        dismiss()
                    }) {
                        Text("移除")
                    }
                },
                dismissButton = { TextButton({ dismiss() }) { Text("取消") } },
            )
        }
    }
}
