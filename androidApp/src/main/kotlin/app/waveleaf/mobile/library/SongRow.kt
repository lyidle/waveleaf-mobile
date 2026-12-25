package app.waveleaf.mobile.library

import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.graphics.Color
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
    compact: Boolean = false,
    mark: (() -> Unit)? = null,
    trailing: @Composable () -> Unit = {},
) {
    val colors = MaterialTheme.colorScheme
    Surface(
        shape = MaterialTheme.shapes.large,
        color = if (active) colors.primaryContainer.copy(alpha = 0.62f) else Color.Transparent,
    ) {
        Row(
            Modifier.fillMaxWidth()
                .combinedClickable(
                    onLongClick = mark,
                    onLongClickLabel = if (mark != null) "批量操作" else null,
                    onClick = play,
                )
                .padding(start = 11.dp, top = 9.dp, bottom = 9.dp, end = 5.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Cover(song.id, Modifier.size(if (compact) 42.dp else 48.dp), label = song.album)
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(
                    song.title,
                    color = if (active) colors.primary else colors.onSurface,
                    fontWeight = FontWeight.SemiBold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
                Text(
                    if (compact) song.artist + " · " + Music.clock(song.duration)
                    else song.artist + " · " + song.album + " · " + Music.clock(song.duration),
                    style = MaterialTheme.typography.bodySmall,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    color = colors.onSurfaceVariant,
                )
            }
            if (compact && active) Mark(Symbol.Stats, colors.primary, 17)
            else if (song.favorite && !compact) Mark(Symbol.Heart, colors.primary, 17, true)
            trailing()
        }
    }
}

@Composable
fun SongRow(
    song: Song,
    active: Boolean,
    play: () -> Unit,
    enqueue: (Boolean) -> Unit,
    mark: () -> Unit,
    favorite: () -> Unit,
    remove: () -> Unit,
    related: (Pair<String, String>) -> Unit,
    add: () -> Unit,
    detach: (() -> Unit)?,
    up: (() -> Unit)?,
    down: (() -> Unit)?,
) {
    var show by remember { mutableStateOf(false) }
    BasicSong(song, active, play, mark = mark) {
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
                DropdownMenuItem(
                    { Text("加入歌单") },
                    {
                        show = false
                        add()
                    },
                )
                if (up != null)
                    DropdownMenuItem(
                        { Text("上移") },
                        {
                            show = false
                            up()
                        },
                    )
                if (down != null)
                    DropdownMenuItem(
                        { Text("下移") },
                        {
                            show = false
                            down()
                        },
                    )
                if (detach != null)
                    DropdownMenuItem(
                        { Text("从歌单移除") },
                        {
                            show = false
                            detach()
                        },
                    )
                if (!active) {
                    DropdownMenuItem(
                        { Text("下一首播放") },
                        {
                            show = false
                            enqueue(true)
                        },
                    )
                    DropdownMenuItem(
                        { Text("加入队尾") },
                        {
                            show = false
                            enqueue(false)
                        },
                    )
                }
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
                if (detach == null)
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
