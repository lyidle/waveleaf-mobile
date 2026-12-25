package app.waveleaf.mobile.library

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedVisibility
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
import app.waveleaf.mobile.playback.LocalQueueOpen
import app.waveleaf.mobile.ui.*

@Composable
internal fun EmptyLibrary(
    tab: Section,
    query: String,
    noMusic: Boolean,
    playlist: Boolean,
    action: () -> Unit,
) {
    Box(Modifier.fillMaxSize()) {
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
    val fixed = list != null || tab == Section.Recent
    val sorted = orderedTracks(source, order, fixed, vm.titles)
    if (sorted == null) {
        LoadingTracks()
        return
    }
    val rows = sorted.rows
    val scroll = rememberLazyListState()
    val scrubbing = remember { mutableStateOf(false) }
    val end = if (sorted.jumps.size > 1) 46.dp else 10.dp
    val batch = remember(rows) { TrackSelection(rows) }
    BackHandler(enabled = batch.enabled && !LocalQueueOpen.current) { batch.dismiss() }
    Column(Modifier.fillMaxSize()) {
        AnimatedVisibility(visible = batch.enabled) {
            TrackSelectionBar(
                batch,
                play = { tracks -> vm.transport.start(tracks, tracks.first()) },
                append = vm.transport::append,
                add = { tracks -> add(tracks.map(Song::id)) },
            )
        }
        Box(Modifier.weight(1f).fillMaxWidth()) {
            SongColumn(
                state = scroll,
                scrubbing = scrubbing,
                contentPadding = PaddingValues(start = 8.dp, end = end, bottom = 14.dp),
            ) {
                item {
                    if (!batch.enabled)
                        TrackToolbar(
                            rows.size,
                            if (fixed) null else order,
                            list != null,
                            play = { vm.transport.start(rows, rows.first()) },
                            select = { batch.enter() },
                            add = { if (list != null) pick(list) else add(rows.map(Song::id)) },
                            sort = {
                                scroll.requestScrollToItem(0)
                                order = it
                            },
                        )
                }
                itemsIndexed(rows, key = { _, track -> track.id }) { index, song ->
                    val position =
                        when {
                            list == null -> -1
                            list.ids.size == rows.size -> index
                            else -> list.ids.indexOf(song.id)
                        }
                    if (batch.enabled) {
                        SelectableSong(song, batch)
                    } else
                        SongRow(
                            song,
                            vm.transport.current == song.id,
                            play = { vm.transport.start(rows, song) },
                            enqueue = { vm.transport.enqueue(song, it) },
                            mark = { batch.enter(song.id) },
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
                                if (
                                    list != null && position >= 0 && position < list.ids.lastIndex
                                ) {
                                    { vm.lists.reorder(list.id, song, 1) }
                                } else null,
                        )
                }
            }
            SongRail(sorted, scroll, Modifier.align(Alignment.CenterEnd)) { scrubbing.value = it }
        }
    }
}
