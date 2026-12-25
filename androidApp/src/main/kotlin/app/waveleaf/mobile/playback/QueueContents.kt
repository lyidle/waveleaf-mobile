package app.waveleaf.mobile.playback

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.MusicModel
import app.waveleaf.mobile.library.BasicSong
import app.waveleaf.mobile.ui.*
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch

@Composable
internal fun QueueContents(vm: MusicModel, close: () -> Unit) {
    val t = vm.transport
    val ids = t.ids
    val index = remember(ids, t.current) { ids.indexOf(t.current).coerceAtLeast(0) }
    val state = rememberLazyListState(index)
    val scope = rememberCoroutineScope()
    val line = with(LocalDensity.current) { 66.dp.roundToPx() }
    fun center(): Int = (line - state.layoutInfo.viewportSize.height).coerceAtMost(0) / 2

    LaunchedEffect(state) {
        snapshotFlow { state.layoutInfo.viewportSize.height }.first { it > 0 }
        if (ids.isNotEmpty()) state.scrollToItem(index, center())
    }
    Row(
        Modifier.fillMaxWidth().heightIn(min = 68.dp).padding(start = 20.dp, end = 6.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f)) {
            Text(
                "播放队列",
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.Bold,
            )
            Text(
                "${ids.size} 首 · ${t.modeLabel}",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }
        Action(Symbol.Locate, "定位当前歌曲", ids.isNotEmpty()) {
            scope.launch { state.animateScrollToItem(index, center()) }
        }
        Action(Symbol.Close, "关闭播放队列", onClick = close)
    }
    HorizontalDivider()
    LazyColumn(
        Modifier.fillMaxSize().edgeScrollbar(state),
        state = state,
        contentPadding = PaddingValues(start = 8.dp, top = 8.dp, end = 10.dp, bottom = 12.dp),
    ) {
        items(ids, key = { it }) { id ->
            vm.byId[id]?.let { song ->
                val active = id == t.current
                Box(Modifier.animateItem()) {
                    BasicSong(
                        song,
                        active,
                        {
                            t.select(id)
                            close()
                        },
                        compact = true,
                    ) {
                        Action(Symbol.MinusCircle, "移出队列，${song.title}") {
                            if (ids.size == 1) close()
                            t.remove(id)
                        }
                    }
                }
            }
        }
    }
}
