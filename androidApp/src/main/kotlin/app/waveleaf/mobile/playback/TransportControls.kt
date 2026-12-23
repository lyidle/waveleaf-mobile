package app.waveleaf.mobile.playback

import androidx.compose.animation.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.*
import app.waveleaf.mobile.core.*
import app.waveleaf.mobile.library.*
import app.waveleaf.mobile.ui.*

@Composable
private fun PlayButton(t: Transport, large: Boolean = false) {
    val colors = MaterialTheme.colorScheme
    val label = if (t.playing) "暂停" else "播放"
    IconButton(
        t::toggle,
        Modifier.size(if (large) 68.dp else 48.dp).semantics { contentDescription = label },
        colors =
            IconButtonDefaults.iconButtonColors(
                containerColor = if (large) colors.primary else colors.primaryContainer,
                contentColor = if (large) colors.onPrimary else colors.onPrimaryContainer,
            ),
    ) {
        Crossfade(t.playing, label = "播放状态") { playing ->
            Mark(
                if (playing) Symbol.Pause else Symbol.Play,
                size = if (large) 32 else 23,
                filled = true,
            )
        }
    }
}

@Composable
fun MiniPlayer(song: Song, vm: MusicModel, queue: () -> Unit) {
    Surface(shadowElevation = 5.dp) {
        Row(
            Modifier.fillMaxWidth()
                .clickable { vm.page = Page.Player }
                .padding(start = 16.dp, end = 6.dp, top = 10.dp, bottom = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Cover(song.id, Modifier.size(46.dp))
            Column(Modifier.weight(1f)) {
                Text(
                    song.title,
                    fontWeight = FontWeight.SemiBold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
                Text(
                    song.artist,
                    style = MaterialTheme.typography.bodySmall,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
            }
            PlayButton(vm.transport)
            Action(Symbol.Queue, "播放队列", onClick = queue)
        }
    }
}

@Composable
internal fun ColumnScope.TransportControls(vm: MusicModel, song: Song, elapsed: State<Long>) {
    val t = vm.transport
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(
                song.title,
                fontWeight = FontWeight.Bold,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                style = MaterialTheme.typography.titleLarge,
            )
            Text(
                song.artist + " · " + song.album,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
        val label = if (song.favorite) "取消收藏" else "收藏"
        IconButton(
            { vm.favorite(song) },
            Modifier.semantics { contentDescription = label },
        ) {
            Mark(Symbol.Heart, MaterialTheme.colorScheme.primary, 25, song.favorite)
        }
    }
    Timeline(elapsed, t.duration.takeIf { it > 0 } ?: song.duration, t::seek)
    Row(
        Modifier.fillMaxWidth().padding(top = 6.dp),
        horizontalArrangement = Arrangement.SpaceEvenly,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Action(Symbol.Previous, "上一首") { t.skip(false) }
        PlayButton(t, true)
        Action(Symbol.Next, "下一首") { t.skip(true) }
    }
    TextButton(t::nextMode) { Text(t.modeLabel) }
}
