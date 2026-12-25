package app.waveleaf.mobile.library

import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.data.MusicFolder
import app.waveleaf.mobile.ui.*

@Composable
internal fun FolderList(
    folders: List<MusicFolder>,
    term: String,
    scan: () -> Unit,
    select: (String) -> Unit,
) {
    val matched =
        remember(folders, term) {
            folders.filter { it.title.contains(term.trim(), ignoreCase = true) }
        }
    val scroll = rememberLazyListState()
    LazyColumn(
        Modifier.fillMaxSize().edgeScrollbar(scroll),
        state = scroll,
        contentPadding = PaddingValues(start = 12.dp, end = 12.dp, bottom = 14.dp),
    ) {
        item {
            TextButton(scan) {
                Mark(Symbol.Add)
                Spacer(Modifier.width(8.dp))
                Text("选择音乐文件夹")
            }
        }
        items(matched, key = { it.key }) { folder ->
            ListItem(
                headlineContent = {
                    Text(
                        folder.title,
                        maxLines = 1,
                        fontWeight = FontWeight.SemiBold,
                        overflow = TextOverflow.Ellipsis,
                    )
                },
                supportingContent = {
                    Secondary(
                        "${folder.ids.size} 首" +
                            if (folder.key == "unfiled") " · 单独添加或未指定文件夹" else ""
                    )
                },
                leadingContent = {
                    Box(
                        Modifier.size(50.dp)
                            .background(
                                MaterialTheme.colorScheme.primaryContainer,
                                RoundedCornerShape(14.dp),
                            ),
                        contentAlignment = Alignment.Center,
                    ) {
                        Mark(Symbol.Folder, MaterialTheme.colorScheme.primary, 26)
                    }
                },
                trailingContent = {
                    Mark(Symbol.Forward, MaterialTheme.colorScheme.onSurfaceVariant, 18)
                },
                modifier =
                    Modifier.clip(RoundedCornerShape(16.dp)).clickable { select(folder.key) },
                colors =
                    ListItemDefaults.colors(
                        containerColor = androidx.compose.ui.graphics.Color.Transparent
                    ),
            )
        }
        if (matched.isEmpty())
            item {
                Secondary(
                    if (term.isBlank()) "选择文件夹后，歌曲会按所在目录分组" else "没有匹配的文件夹",
                    Modifier.padding(14.dp),
                )
            }
    }
}
