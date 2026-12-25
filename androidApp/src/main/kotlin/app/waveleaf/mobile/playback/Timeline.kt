package app.waveleaf.mobile.playback

import androidx.compose.animation.*
import androidx.compose.animation.core.tween
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.*
import androidx.lifecycle.*
import androidx.lifecycle.compose.LocalLifecycleOwner
import app.waveleaf.mobile.Transport
import app.waveleaf.mobile.core.*
import app.waveleaf.mobile.ui.*
import kotlinx.coroutines.*

@Composable
fun rememberPlaybackPosition(transport: Transport, interval: Long = 240L): State<Long> {
    val owner = LocalLifecycleOwner.current
    val playing = transport.playing
    return produceState(transport.position(), owner, playing, transport.seekRevision, interval) {
        owner.lifecycle.repeatOnLifecycle(Lifecycle.State.STARTED) {
            value = transport.position()
            while (playing && isActive) {
                delay(interval)
                value = transport.position()
            }
        }
    }
}

@Composable
fun Timeline(position: State<Long>, total: Long, seek: (Long) -> Unit) {
    var drag by remember { mutableStateOf<Float?>(null) }
    val now = drag?.toLong() ?: position.value
    Slider(
        now.toFloat().coerceIn(0f, total.coerceAtLeast(1).toFloat()),
        onValueChange = { drag = it },
        onValueChangeFinished = {
            drag?.let { seek(it.toLong()) }
            drag = null
        },
        enabled = total > 0,
        valueRange = 0f..total.coerceAtLeast(1).toFloat(),
    )
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
        Secondary(Music.clock(now))
        Secondary(Music.clock(total))
    }
}

@Composable
fun LyricList(
    lyrics: Lyrics,
    position: State<Long>,
    palette: String,
    seek: (Long) -> Unit,
    import: () -> Unit,
) {
    if (lyrics.lines.isEmpty()) {
        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
            OutlinedButton(import) { Text("导入 LRC 或文本歌词") }
        }
        return
    }
    val colors = MaterialTheme.colorScheme
    val dark = LocalDark.current
    val lyricFont = lyricFont()
    val swatch =
        remember(palette, dark) { listOf(false, true).map { lyricColor(palette, dark, it) } }
    val index by remember(lyrics, position) { derivedStateOf { lyrics.index(position.value) } }
    val state = rememberLazyListState()
    LaunchedEffect(index, lyrics) {
        if (index >= 0) state.animateScrollToItem(index)
    }
    BoxWithConstraints(Modifier.fillMaxSize()) {
        LazyColumn(
            Modifier.fillMaxSize().edgeScrollbar(state),
            state = state,
            contentPadding = PaddingValues(vertical = maxHeight * 0.36f),
        ) {
            itemsIndexed(lyrics.lines) { key, line ->
                val on = key == index
                val custom = swatch[if (on) 1 else 0]
                val color by
                    animateColorAsState(
                        when {
                            custom >= 0 -> Color(0xff000000L + custom)
                            on -> colors.primary
                            else -> colors.onSurfaceVariant
                        },
                        tween(200),
                        label = "歌词高亮",
                    )
                Text(
                    line.text,
                    Modifier.fillMaxWidth()
                        .clickable(enabled = lyrics.timed) { seek(line.milliseconds) }
                        .padding(vertical = 12.dp),
                    textAlign = TextAlign.Center,
                    color = color,
                    fontFamily = lyricFont,
                    fontSize = 19.sp,
                    lineHeight = 28.sp,
                    fontWeight = if (on) FontWeight.Bold else FontWeight.Medium,
                )
            }
        }
    }
}
