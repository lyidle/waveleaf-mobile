package app.waveleaf.mobile.playback

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.*
import app.waveleaf.mobile.library.*
import app.waveleaf.mobile.ui.*

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun QueueSheet(vm: MusicModel, close: () -> Unit) {
    val t = vm.transport
    val state = rememberLazyListState(t.ids.indexOf(t.current).coerceAtLeast(0))
    ModalBottomSheet(onDismissRequest = close) {
        Text(
            "播放队列 · " + t.ids.size,
            Modifier.padding(horizontal = 18.dp),
            style = MaterialTheme.typography.titleLarge,
        )
        LazyColumn(Modifier.fillMaxWidth(), state = state, contentPadding = PaddingValues(12.dp)) {
            items(t.ids, key = { it }) { id ->
                vm.byId[id]?.let { song ->
                    BasicSong(song, id == t.current, { t.select(id) }) {
                        Action(Symbol.Close, "移出队列") {
                            t.remove(id)
                            if (t.ids.size <= 1) close()
                        }
                    }
                }
            }
        }
    }
}
