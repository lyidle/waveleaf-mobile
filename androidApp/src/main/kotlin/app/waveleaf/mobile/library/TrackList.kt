package app.waveleaf.mobile.library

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
import app.waveleaf.mobile.data.Playlist
import app.waveleaf.mobile.ui.*

@Composable
internal fun EmptyLibrary(
    tab: Section,
    query: String,
    noMusic: Boolean,
    playlist: Boolean,
    action: () -> Unit,
) {
    Box(Modifier.fillMaxSize().padding(bottom = if (noMusic) 0.dp else 82.dp)) {
        EmptyState(
            tab.icon,
            when {
                query.isNotEmpty() -> "没有匹配的歌曲"
                noMusic -> "把喜欢的音乐放进来"
                playlist -> "歌单里还没有歌曲"
                tab == Section.Recent -> "还没有播放记录"
                tab == Section.Favorites -> "暂无收藏"
                else -> "这里还没有音乐"
            },
            when {
                noMusic -> "选择歌曲或文件夹，音频保留在原位置。"
                playlist -> "从本地音乐库选择歌曲"
                tab == Section.Recent -> "这里会显示最近播放的 100 首歌曲"
                else -> "试试其他歌曲或关键词"
            },
            when {
                query.isNotEmpty() -> "清空搜索"
                noMusic -> "添加音乐"
                playlist -> "添加歌曲"
                else -> "查看歌曲"
            },
            action,
        )
    }
}

private enum class Order(val label: String) {
    Name("歌曲名"),
    Artist("歌手"),
    Album("专辑"),
    Duration("时长"),
}

@Composable
internal fun TrackList(
    vm: MusicModel,
    tab: Section,
    source: List<Song>,
    list: Playlist?,
    add: (List<String>) -> Unit,
    remove: (Song) -> Unit,
    related: (Pair<String, String>) -> Unit,
    pick: (Playlist) -> Unit,
) {
    var order by rememberSaveable { mutableStateOf(Order.Name) }
    var menu by remember { mutableStateOf(false) }
    val fixed = list != null || tab == Section.Recent
    val rows =
        remember(source, order, fixed) {
            when {
                fixed || order == Order.Name -> source
                order == Order.Duration -> source.sortedByDescending { it.duration }
                order == Order.Album -> source.sortedBy { it.album.lowercase() }
                else -> source.sortedBy { it.artist.lowercase() }
            }
        }
    LazyColumn(
        Modifier.fillMaxSize(),
        contentPadding = PaddingValues(start = 8.dp, end = 8.dp, bottom = 110.dp),
    ) {
        item {
            Row(
                Modifier.fillMaxWidth().heightIn(min = 52.dp).padding(horizontal = 3.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                TextButton({ vm.transport.start(rows, rows.first()) }) {
                    Mark(Symbol.Play, size = 17, filled = true)
                    Spacer(Modifier.width(5.dp))
                    Text("播放全部 (${rows.size})")
                }
                Spacer(Modifier.weight(1f))
                if (list != null) Action(Symbol.Add, "添加到此歌单") { pick(list) }
                else Action(Symbol.PlusList, "全部加入歌单") { add(rows.map { it.id }) }
                if (!fixed)
                    Box {
                        Action(Symbol.Sort, "排序") { menu = true }
                        DropdownMenu(menu, { menu = false }) {
                            Order.entries.forEach { item ->
                                DropdownMenuItem(
                                    { Text(item.label) },
                                    {
                                        order = item
                                        menu = false
                                    },
                                    trailingIcon = {
                                        if (order == item)
                                            Mark(
                                                Symbol.Check,
                                                MaterialTheme.colorScheme.primary,
                                                18,
                                            )
                                    },
                                )
                            }
                        }
                    }
            }
        }
        itemsIndexed(rows, key = { _, track -> track.id }) { index, song ->
            val position =
                when {
                    list == null -> -1
                    list.ids.size == rows.size -> index
                    else -> list.ids.indexOf(song.id)
                }
            SongRow(
                song,
                vm.transport.current == song.id,
                play = { vm.transport.start(rows, song) },
                next = { vm.transport.queueNext(song) },
                favorite = { vm.favorite(song) },
                remove = { remove(song) },
                related = related,
                add = { add(listOf(song.id)) },
                detach =
                    if (list != null) {
                        { vm.lists.detach(list.id, song) }
                    } else null,
                up =
                    if (list != null && position > 0) {
                        { vm.lists.reorder(list.id, song, -1) }
                    } else null,
                down =
                    if (list != null && position >= 0 && position < list.ids.lastIndex) {
                        { vm.lists.reorder(list.id, song, 1) }
                    } else null,
            )
        }
    }
}
