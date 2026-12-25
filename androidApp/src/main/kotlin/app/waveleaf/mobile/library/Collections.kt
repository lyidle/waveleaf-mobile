package app.waveleaf.mobile.library

import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.shape.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.core.Song
import app.waveleaf.mobile.data.Playlist
import app.waveleaf.mobile.ui.*

@Composable
internal fun PlaylistCover(list: Playlist) {
    val first = list.ids.firstOrNull()
    if (first != null) Cover(first, Modifier.size(52.dp))
    else
        Box(
            Modifier.size(52.dp)
                .background(MaterialTheme.colorScheme.primaryContainer, RoundedCornerShape(12.dp)),
            contentAlignment = Alignment.Center,
        ) {
            Mark(Symbol.ListView, MaterialTheme.colorScheme.primary)
        }
}

@Composable
internal fun Playlists(
    lists: List<Playlist>,
    query: String,
    create: () -> Unit,
    open: (Playlist) -> Unit,
    rename: (Playlist) -> Unit,
    delete: (Playlist) -> Unit,
) {
    val filtered =
        remember(lists, query) {
            lists.filter { it.name.contains(query.trim(), ignoreCase = true) }
        }
    val scroll = rememberLazyListState()
    LazyColumn(
        Modifier.fillMaxSize().edgeScrollbar(scroll),
        state = scroll,
        contentPadding = PaddingValues(start = 14.dp, end = 14.dp, bottom = 14.dp),
    ) {
        item {
            TextButton(create) {
                Mark(Symbol.Add, size = 20)
                Text("新建歌单")
            }
        }
        if (filtered.isEmpty())
            item {
                Secondary(
                    if (lists.isEmpty()) "新建歌单，把喜欢的歌曲放在一起" else "没有匹配的歌单",
                    Modifier.padding(12.dp),
                )
            }
        items(filtered, key = { it.id }) { list ->
            var show by remember { mutableStateOf(false) }
            ListItem(
                headlineContent = {
                    Text(
                        list.name,
                        maxLines = 2,
                        overflow = TextOverflow.Ellipsis,
                        fontWeight = FontWeight.Medium,
                    )
                },
                leadingContent = { PlaylistCover(list) },
                supportingContent = { Secondary("${list.ids.size} 首") },
                trailingContent = {
                    Box {
                        Action(Symbol.More, "歌单操作") { show = true }
                        DropdownMenu(show, { show = false }) {
                            DropdownMenuItem(
                                { Text("重命名") },
                                {
                                    show = false
                                    rename(list)
                                },
                            )
                            DropdownMenuItem(
                                { Text("删除歌单", color = MaterialTheme.colorScheme.error) },
                                {
                                    show = false
                                    delete(list)
                                },
                            )
                        }
                    }
                },
                colors =
                    ListItemDefaults.colors(containerColor = MaterialTheme.colorScheme.background),
                modifier = Modifier.clip(RoundedCornerShape(15.dp)).clickable { open(list) },
            )
        }
    }
}

@Composable
internal fun CollectionGrid(rows: List<Song>, artists: Boolean, open: (String) -> Unit) {
    val groups =
        remember(rows, artists) {
            rows
                .groupBy { if (artists) it.artist else it.album }
                .entries
                .sortedBy { it.key.lowercase() }
        }
    val grid = androidx.compose.foundation.lazy.grid.rememberLazyGridState()
    LazyVerticalGrid(
        GridCells.Adaptive(if (artists) 106.dp else 136.dp),
        Modifier.fillMaxSize().edgeScrollbar(grid),
        state = grid,
        contentPadding = PaddingValues(start = 18.dp, end = 18.dp, top = 12.dp, bottom = 14.dp),
        verticalArrangement = Arrangement.spacedBy(20.dp),
        horizontalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        items(groups, key = { it.key }) { group ->
            val first = group.value.first()
            Column(
                Modifier.clip(RoundedCornerShape(16.dp))
                    .clickable { open(group.key) }
                    .padding(bottom = 4.dp),
                horizontalAlignment =
                    if (artists) Alignment.CenterHorizontally else Alignment.Start,
            ) {
                Cover(
                    first.id,
                    Modifier.fillMaxWidth()
                        .aspectRatio(1f)
                        .then(if (artists) Modifier.clip(CircleShape) else Modifier),
                    medium = true,
                    label = group.key,
                    portrait = artists,
                    others = remember(group) { group.value.take(4).drop(1).map { it.id } },
                )
                Text(
                    group.key,
                    Modifier.padding(top = 9.dp, start = 2.dp),
                    fontWeight = FontWeight.SemiBold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
                Text(
                    if (artists) "${group.value.size} 首"
                    else "${first.artist} · ${group.value.size} 首",
                    Modifier.padding(start = 2.dp),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
            }
        }
    }
}
