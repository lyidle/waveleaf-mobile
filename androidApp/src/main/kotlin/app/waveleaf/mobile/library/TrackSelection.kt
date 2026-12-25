package app.waveleaf.mobile.library

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.waveleaf.mobile.core.Song
import app.waveleaf.mobile.ui.*

/** Only store exceptions when selecting everything in a large collection. */
internal class TrackSelection(private val rows: List<Song>) {
    var enabled by mutableStateOf(false)
        private set

    private var all by mutableStateOf(false)
    private val exceptions = mutableStateMapOf<String, Unit>()

    val count
        get() = if (all) rows.size - exceptions.size else exceptions.size

    val complete
        get() = count == rows.size

    fun contains(id: String) = all != exceptions.containsKey(id)

    fun enter(first: String? = null) {
        enabled = true
        if (first != null) toggle(first)
    }

    fun dismiss() {
        enabled = false
        all = false
        exceptions.clear()
    }

    fun toggle(id: String) {
        if (exceptions.remove(id) == null) exceptions[id] = Unit
    }

    fun toggleAll() {
        all = !complete
        exceptions.clear()
    }

    fun perform(action: (List<Song>) -> Unit) {
        if (count == 0) return
        val tracks = if (complete) rows else rows.filter { contains(it.id) }
        action(tracks)
        dismiss()
    }
}

@Composable
internal fun SelectableSong(track: Song, selection: TrackSelection) {
    val checked = selection.contains(track.id)
    Box(Modifier.semantics(mergeDescendants = true) { selected = checked }) {
        BasicSong(track, checked, { selection.toggle(track.id) }) {
            Checkbox(checked, null, Modifier.padding(horizontal = 11.dp))
        }
    }
}

@Composable
internal fun TrackSelectionBar(
    selection: TrackSelection,
    play: (List<Song>) -> Unit,
    append: (List<Song>) -> Unit,
    add: (List<Song>) -> Unit,
) {
    val available = selection.count > 0
    var menu by remember { mutableStateOf(false) }
    BoxWithConstraints(Modifier.fillMaxWidth()) {
        val compact = maxWidth < 365.dp || LocalDensity.current.fontScale > 1.25f
        Row(
            Modifier.fillMaxWidth().padding(horizontal = 4.dp).heightIn(min = 52.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Action(Symbol.Close, "取消多选", onClick = selection::dismiss)
            BasicText(
                "已选 ${selection.count} 首",
                Modifier.weight(1f),
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                style = MaterialTheme.typography.titleSmall.copy(color = LocalContentColor.current),
                autoSize = TextAutoSize.StepBased(11.sp, 14.sp, 1.sp),
            )
            Action(
                Symbol.SelectRows,
                if (selection.complete) "取消全选" else "全选",
                onClick = selection::toggleAll,
            )
            Action(Symbol.Play, "播放选中歌曲", available) { selection.perform(play) }
            if (compact)
                Box {
                    Action(Symbol.More, "更多批量操作", available) { menu = true }
                    DropdownMenu(menu, { menu = false }) {
                        DropdownMenuItem(
                            { Text("加入队尾") },
                            {
                                menu = false
                                selection.perform(append)
                            },
                        )
                        DropdownMenuItem(
                            { Text("加入歌单") },
                            {
                                menu = false
                                selection.perform(add)
                            },
                        )
                    }
                }
            else {
                Action(Symbol.Order, "选中歌曲加入队尾", available) { selection.perform(append) }
                Action(Symbol.PlusList, "选中歌曲加入歌单", available) { selection.perform(add) }
            }
        }
    }
}
