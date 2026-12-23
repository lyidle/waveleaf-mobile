package app.waveleaf.mobile.library

import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.core.*
import app.waveleaf.mobile.ui.*

@Composable
fun BasicSong(
    song: Song,
    active: Boolean,
    play: () -> Unit,
    trailing: @Composable () -> Unit = {},
) {
    val colors = MaterialTheme.colorScheme
    Surface(onClick = play, shape = MaterialTheme.shapes.large) {
        Row(
            Modifier.fillMaxWidth().padding(start = 11.dp, top = 11.dp, bottom = 11.dp, end = 5.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Cover(song.id, Modifier.size(48.dp))
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(
                    song.title,
                    color = if (active) colors.primary else colors.onSurface,
                    fontWeight = FontWeight.SemiBold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
                Text(
                    song.artist + " · " + Music.clock(song.duration),
                    style = MaterialTheme.typography.bodySmall,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    color = colors.onSurfaceVariant,
                )
            }
            if (song.favorite) Mark(Symbol.Heart, colors.primary, 17, true)
            trailing()
        }
    }
}

@Composable
fun SongRow(
    song: Song,
    active: Boolean,
    play: () -> Unit,
    next: () -> Unit,
    favorite: () -> Unit,
    remove: () -> Unit,
    related: (Pair<String, String>) -> Unit,
) {
    var show by remember { mutableStateOf(false) }
    BasicSong(song, active, play) {
        Box {
            Action(Symbol.More, "歌曲操作") { show = true }
            DropdownMenu(show, { show = false }) {
                DropdownMenuItem(
                    { Text(if (song.favorite) "取消收藏" else "收藏") },
                    {
                        show = false
                        favorite()
                    },
                )
                if (!active)
                    DropdownMenuItem(
                        { Text("下一首播放") },
                        {
                            show = false
                            next()
                        },
                    )
                DropdownMenuItem(
                    { Text("查看专辑") },
                    {
                        show = false
                        related("album" to song.album)
                    },
                )
                DropdownMenuItem(
                    { Text("查看歌手") },
                    {
                        show = false
                        related("artist" to song.artist)
                    },
                )
                DropdownMenuItem(
                    { Text("从音乐库移除") },
                    {
                        show = false
                        remove()
                    },
                )
            }
        }
    }
}
