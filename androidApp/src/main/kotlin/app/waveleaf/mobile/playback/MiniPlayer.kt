package app.waveleaf.mobile.playback

import androidx.compose.animation.*
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.*
import app.waveleaf.mobile.core.*
import app.waveleaf.mobile.library.Cover
import app.waveleaf.mobile.ui.*

@Composable
fun MiniPlayer(song: Song, vm: MusicModel, queue: () -> Unit) {
    val t = vm.transport
    Surface(
        Modifier.widthIn(max = 720.dp).padding(horizontal = 12.dp, vertical = 10.dp),
        shape = RoundedCornerShape(21.dp),
        color = MaterialTheme.colorScheme.surface,
        shadowElevation = 6.dp,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.6f)),
    ) {
        Box(
            Modifier.fillMaxWidth()
                .pointerInput(t) {
                    val distance = 58.dp.toPx()
                    var offset = 0f
                    detectHorizontalDragGestures(
                        onDragStart = { offset = 0f },
                        onDragEnd = {
                            if (kotlin.math.abs(offset) >= distance) t.skip(offset < 0f)
                        },
                    ) { change, delta ->
                        change.consume()
                        offset += delta
                    }
                }
                .clickable(onClickLabel = "展开播放器") { vm.page = Page.Player }
        ) {
            Row(
                Modifier.fillMaxWidth()
                    .padding(start = 10.dp, end = 5.dp, top = 9.dp, bottom = 10.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Crossfade(song, Modifier.weight(1f), label = "切换曲目") { track ->
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(11.dp),
                    ) {
                        Cover(track.id, Modifier.size(45.dp), label = track.album)
                        Column(Modifier.weight(1f)) {
                            Text(
                                track.title,
                                fontWeight = FontWeight.SemiBold,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis,
                            )
                            Text(
                                track.artist,
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis,
                            )
                        }
                    }
                }
                PlayButton(t)
                Action(Symbol.Queue, "播放队列", onClick = queue)
            }
            val position = rememberPlaybackPosition(t, 1000L)
            val total = t.duration.takeIf { it > 0 } ?: song.duration
            if (total > 0) {
                val ink = MaterialTheme.colorScheme.primary
                // Read the clock in the draw phase. Track text and artwork stay unchanged.
                Canvas(
                    Modifier.align(Alignment.BottomCenter)
                        .fillMaxWidth()
                        .height(3.dp)
                        .padding(horizontal = 14.dp)
                ) {
                    drawRect(ink.copy(alpha = 0.12f))
                    val part = (position.value.toFloat() / total).coerceIn(0f, 1f)
                    drawRect(ink, size = Size(size.width * part, size.height))
                }
            }
        }
    }
}
