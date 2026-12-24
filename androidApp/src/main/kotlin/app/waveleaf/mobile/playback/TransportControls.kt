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
import app.waveleaf.mobile.ui.*

@Composable
internal fun PlayButton(t: Transport, large: Boolean = false) {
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
internal fun TransportControls(
    vm: MusicModel,
    song: Song,
    elapsed: State<Long>,
    queue: () -> Unit,
) {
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
        Modifier.fillMaxWidth().padding(top = 6.dp, bottom = 12.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        val icon =
            when (t.mode) {
                1 -> Symbol.Loop
                2 -> Symbol.RepeatOne
                3 -> Symbol.Shuffle
                else -> Symbol.Order
            }
        Action(icon, t.modeLabel, onClick = t::nextMode)
        Action(Symbol.Previous, "上一首") { t.skip(false) }
        PlayButton(t, true)
        Action(Symbol.Next, "下一首") { t.skip(true) }
        Action(Symbol.Queue, "播放队列", onClick = queue)
    }
}
