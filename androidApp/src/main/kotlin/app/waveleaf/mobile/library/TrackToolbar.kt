package app.waveleaf.mobile.library

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.*
import app.waveleaf.mobile.ui.*

/** Keep actions grouped at the end, including in landscape and split screen. */
@Composable
internal fun TrackToolbar(
    count: Int,
    order: Order?,
    playlist: Boolean,
    play: () -> Unit,
    select: () -> Unit,
    add: () -> Unit,
    sort: (Order) -> Unit,
) {
    var menu by remember { mutableStateOf(false) }
    val action = if (playlist) "添加到此歌单" else "全部加入歌单"
    BoxWithConstraints(Modifier.fillMaxWidth().heightIn(min = 52.dp).padding(horizontal = 3.dp)) {
        val compact = order != null && (maxWidth < 308.dp || LocalDensity.current.fontScale > 1.25f)
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.weight(1f)) {
                TextButton(play, contentPadding = PaddingValues(6.dp)) {
                    Mark(Symbol.Play, size = 17, filled = true)
                    Spacer(Modifier.width(5.dp))
                    BasicText(
                        "播放全部 ($count)",
                        style =
                            MaterialTheme.typography.labelLarge.copy(
                                color = LocalContentColor.current
                            ),
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                        autoSize = TextAutoSize.StepBased(11.sp, 14.sp, 1.sp),
                    )
                }
            }
            Action(Symbol.SelectRows, "批量操作", onClick = select)
            if (!compact)
                Action(if (playlist) Symbol.Add else Symbol.PlusList, action, onClick = add)
            if (order != null)
                Box {
                    Action(
                        if (compact) Symbol.More else Symbol.Sort,
                        if (compact) "更多列表操作" else "排序",
                    ) {
                        menu = true
                    }
                    DropdownMenu(menu, { menu = false }) {
                        if (compact) {
                            DropdownMenuItem(
                                { Text(action) },
                                {
                                    menu = false
                                    add()
                                },
                                leadingIcon = { Mark(Symbol.PlusList, size = 18) },
                            )
                            HorizontalDivider()
                        }
                        Order.entries.forEach { item ->
                            DropdownMenuItem(
                                { Text(if (compact) "按${item.label}排序" else item.label) },
                                {
                                    menu = false
                                    if (item != order) sort(item)
                                },
                                trailingIcon = {
                                    if (order == item)
                                        Mark(Symbol.Check, MaterialTheme.colorScheme.primary, 18)
                                },
                            )
                        }
                    }
                }
        }
    }
}
