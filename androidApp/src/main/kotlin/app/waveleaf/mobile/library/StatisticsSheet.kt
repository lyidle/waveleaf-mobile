package app.waveleaf.mobile.library

import androidx.compose.animation.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.*
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.MusicModel
import app.waveleaf.mobile.data.*
import app.waveleaf.mobile.ui.*
import kotlinx.coroutines.CancellationException

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun StatisticsSheet(vm: MusicModel, dismiss: () -> Unit) {
    var active by rememberSaveable { mutableStateOf(Period.Week) }
    val version by Listening.version.collectAsState()
    var summary by remember { mutableStateOf<Statistics?>(null) }
    var failed by remember { mutableStateOf(false) }
    LaunchedEffect(active, version, vm.songs) {
        failed = false
        try {
            summary = vm.statistics(active)
        } catch (e: CancellationException) {
            throw e
        } catch (_: Exception) {
            summary = null
            failed = true
        }
    }
    ModalBottomSheet(
        dismiss,
        sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true),
    ) {
        Column(
            Modifier.fillMaxWidth(),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Text(
                "收听统计",
                Modifier.padding(start = 21.dp),
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.Bold,
            )
            Box(Modifier.padding(horizontal = 16.dp)) {
                Segments(Period.entries.map { it.label }, active.ordinal) {
                    active = Period.entries[it]
                }
            }
            val stats = summary
            if (stats == null) {
                if (failed) Secondary("无法读取播放记录", Modifier.padding(14.dp))
                else LinearProgressIndicator(Modifier.fillMaxWidth())
            } else {
                val ranked = remember(stats, vm.byId) { stats.top.mapNotNull { vm.byId[it.id] } }
                val scroll = rememberLazyListState()
                LazyColumn(
                    Modifier.fillMaxWidth().weight(1f, fill = false).edgeScrollbar(scroll),
                    state = scroll,
                    contentPadding = PaddingValues(start = 16.dp, end = 16.dp, bottom = 28.dp),
                ) {
                    item {
                        AnimatedContent(stats, label = "收听统计") { totals ->
                            Row(
                                Modifier.fillMaxWidth()
                                    .background(
                                        MaterialTheme.colorScheme.surface,
                                        RoundedCornerShape(18.dp),
                                    )
                                    .padding(vertical = 18.dp),
                                horizontalArrangement = Arrangement.SpaceEvenly,
                            ) {
                                Metric(totals.total, "播放次数")
                                Metric(totals.tracks, "歌曲")
                                Metric(totals.artists, "歌手")
                                Metric(totals.albums, "专辑")
                            }
                        }
                        Secondary(
                            "歌曲开始播放时计数，暂停后继续只算一次。",
                            Modifier.padding(horizontal = 5.dp, vertical = 12.dp),
                        )
                        Text(
                            if (stats.tracks == 0) "这段时间还没有收听记录" else "常听歌曲",
                            Modifier.padding(5.dp),
                            fontWeight = FontWeight.SemiBold,
                        )
                    }
                    items(stats.top, key = { it.id }) { row ->
                        vm.byId[row.id]?.let { song ->
                            BasicSong(
                                song,
                                vm.transport.current == row.id,
                                {
                                    vm.transport.start(ranked, song)
                                    dismiss()
                                },
                            ) {
                                Secondary("${row.plays} 次", Modifier.padding(end = 6.dp))
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun Metric(value: Number, label: String) {
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        Text(
            value.toString(),
            fontWeight = FontWeight.Bold,
            color = MaterialTheme.colorScheme.primary,
            style = MaterialTheme.typography.titleLarge,
        )
        Secondary(label)
    }
}
