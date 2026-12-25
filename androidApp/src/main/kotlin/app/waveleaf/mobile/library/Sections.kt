package app.waveleaf.mobile.library

import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.selection.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.MusicModel
import app.waveleaf.mobile.core.*
import app.waveleaf.mobile.ui.*

internal enum class Section(val title: String, val icon: Symbol) {
    Songs("歌曲", Symbol.Music),
    Albums("专辑", Symbol.Disc),
    Artists("歌手", Symbol.Artist),
    Favorites("收藏", Symbol.Heart),
    Playlists("歌单", Symbol.ListView),
    Recent("最近", Symbol.Clock),
    Folders("文件夹", Symbol.Folder),
}

@Composable
internal fun Sections(active: Section, choose: (Section) -> Unit) {
    val colors = MaterialTheme.colorScheme
    val state = rememberLazyListState()
    LaunchedEffect(active) {
        val items = state.layoutInfo.visibleItemsInfo
        val current = items.find { it.index == active.ordinal }
        if (
            current == null ||
                current.offset < 0 ||
                current.offset + current.size > state.layoutInfo.viewportEndOffset
        ) {
            state.animateScrollToItem(active.ordinal)
        }
    }
    LazyRow(
        modifier = Modifier.fillMaxWidth().selectableGroup(),
        state = state,
        contentPadding = PaddingValues(horizontal = 10.dp),
        horizontalArrangement = Arrangement.spacedBy(2.dp),
    ) {
        items(Section.entries, key = { it.name }) { tab ->
            val on = active == tab
            val ink by
                animateColorAsState(
                    if (on) colors.primary else colors.onSurfaceVariant,
                    label = "分类颜色",
                )
            val width by animateDpAsState(if (on) 24.dp else 0.dp, label = "当前分类")
            Column(
                Modifier.clip(RoundedCornerShape(14.dp))
                    .selectable(on, role = Role.Tab) { choose(tab) }
                    .heightIn(min = 48.dp)
                    .widthIn(min = 54.dp)
                    .padding(horizontal = 10.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.Center,
            ) {
                Text(
                    tab.title,
                    style = MaterialTheme.typography.titleMedium,
                    color = ink,
                    fontWeight = if (on) FontWeight.Bold else FontWeight.Normal,
                )
                Spacer(Modifier.height(5.dp))
                Box(Modifier.width(width).height(3.dp).background(ink, RoundedCornerShape(2.dp)))
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun CategorySheet(
    vm: MusicModel,
    current: Section,
    choose: (Section) -> Unit,
    archive: () -> Unit,
    stats: () -> Unit,
    dismiss: () -> Unit,
) {
    val counts =
        remember(vm.songs, vm.history, vm.lists.entries, vm.folders) {
            listOf(
                vm.songs.size,
                vm.songs.map { it.album }.distinct().size,
                vm.songs.map { it.artist }.distinct().size,
                vm.songs.count { it.favorite },
                vm.lists.entries.size,
                vm.history.size,
                vm.folders.size,
            )
        }
    ModalBottomSheet(
        dismiss,
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true),
    ) {
        val scroll = rememberLazyListState()
        LazyColumn(
            Modifier.fillMaxWidth().edgeScrollbar(scroll),
            state = scroll,
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, bottom = 24.dp),
        ) {
            item {
                Text(
                    "音乐库",
                    Modifier.padding(10.dp),
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.Bold,
                )
            }
            items(Section.entries, key = { it.name }) { s ->
                val colors = MaterialTheme.colorScheme
                Surface(
                    onClick = {
                        choose(s)
                        dismiss()
                    },
                    shape = RoundedCornerShape(16.dp),
                    color =
                        if (s == current) colors.primaryContainer
                        else androidx.compose.ui.graphics.Color.Transparent,
                ) {
                    Row(
                        Modifier.fillMaxWidth().heightIn(min = 54.dp).padding(horizontal = 14.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(16.dp),
                    ) {
                        Mark(s.icon, colors.primary)
                        Text(if (s == Section.Recent) "最近播放" else s.title, Modifier.weight(1f))
                        Secondary(counts[s.ordinal].toString())
                    }
                }
            }
            item {
                HorizontalDivider(Modifier.padding(vertical = 10.dp))
                TextButton({
                    dismiss()
                    stats()
                }) {
                    Mark(Symbol.Stats)
                    Spacer(Modifier.width(12.dp))
                    Text("收听统计")
                }
                TextButton(
                    {
                        dismiss()
                        archive()
                    },
                    enabled = !vm.exporting,
                ) {
                    Mark(Symbol.Export)
                    Spacer(Modifier.width(12.dp))
                    Text("导出音乐库资料")
                }
            }
        }
    }
}
