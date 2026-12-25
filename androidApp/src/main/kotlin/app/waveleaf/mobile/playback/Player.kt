package app.waveleaf.mobile.playback

import androidx.activity.compose.*
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.*
import androidx.compose.ui.draw.clip
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.*
import app.waveleaf.mobile.library.*
import app.waveleaf.mobile.ui.*

@Composable
fun PlayerPage(vm: MusicModel, openQueue: () -> Unit) {
    val t = vm.transport
    val song = vm.now
    val back = { vm.page = Page.Library }
    BackHandler(enabled = !LocalQueueOpen.current, onBack = back)
    if (song == null) {
        LaunchedEffect(Unit) { back() }
        return
    }
    var lyrics by rememberSaveable { mutableStateOf(false) }
    var adding by remember { mutableStateOf<String?>(null) }
    val picker =
        rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument(), vm::importLyrics)
    val import = {
        vm.lyricTarget = song.id
        picker.launch(arrayOf("*/*"))
    }
    var lastMode by remember { mutableIntStateOf(t.mode) }
    var indicatingMode by remember { mutableStateOf(false) }
    LaunchedEffect(t.mode) {
        if (lastMode != t.mode) {
            lastMode = t.mode
            indicatingMode = true
            kotlinx.coroutines.delay(1500)
            indicatingMode = false
        }
    }
    val elapsed = rememberPlaybackPosition(t)
    Column(
        Modifier.fillMaxSize().background(playerBackground(song.id, song.album)),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        TitleBar(if (indicatingMode) t.modeLabel else "正在播放", back) {
            Action(Symbol.PlusList, "加入歌单") { adding = song.id }
            Action(Symbol.Import, "导入歌词", onClick = import)
        }
        BoxWithConstraints(
            Modifier.widthIn(max = 1100.dp).fillMaxSize().padding(horizontal = 20.dp)
        ) {
            val media: @Composable (Modifier) -> Unit = { modifier ->
                MediaPanel(
                    modifier,
                    vm,
                    song.id,
                    song.album,
                    elapsed,
                    lyrics,
                    { lyrics = it },
                    import,
                )
            }
            if (maxWidth >= 680.dp || (maxWidth >= 480.dp && maxHeight < 480.dp)) {
                Row(
                    Modifier.fillMaxSize(),
                    horizontalArrangement = Arrangement.spacedBy(24.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    media(Modifier.weight(1f).fillMaxHeight())
                    val scroll = rememberScrollState()
                    Column(
                        Modifier.weight(1f).edgeScrollbar(scroll).verticalScroll(scroll),
                        horizontalAlignment = Alignment.CenterHorizontally,
                    ) {
                        TransportControls(vm, song, elapsed, openQueue)
                    }
                }
            } else {
                val compact = maxHeight < 460.dp
                val scroll = rememberScrollState()
                Column(
                    Modifier.fillMaxSize()
                        .then(
                            if (compact) Modifier.edgeScrollbar(scroll).verticalScroll(scroll)
                            else Modifier
                        ),
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    media(if (compact) Modifier.height(220.dp) else Modifier.weight(1f))
                    TransportControls(vm, song, elapsed, openQueue)
                }
            }
        }
    }
    adding?.let { AddToPlaylist(vm, listOf(it)) { adding = null } }
}

@Composable
private fun MediaPanel(
    modifier: Modifier,
    vm: MusicModel,
    id: String,
    album: String,
    elapsed: State<Long>,
    lyrics: Boolean,
    change: (Boolean) -> Unit,
    import: () -> Unit,
) {
    Column(modifier.fillMaxWidth()) {
        Segments(listOf("封面", "歌词"), if (lyrics) 1 else 0) { change(it == 1) }
        BoxWithConstraints(
            Modifier.weight(1f).fillMaxWidth().padding(vertical = 12.dp),
            contentAlignment = Alignment.Center,
        ) {
            val size = minOf(maxWidth, maxHeight, 360.dp)
            Crossfade(lyrics, Modifier.fillMaxSize(), label = "封面与歌词") { visible ->
                if (visible) {
                    DisposableEffect(vm) {
                        vm.showLyrics(true)
                        onDispose { vm.showLyrics(false) }
                    }
                    LyricList(vm.lyrics, elapsed, vm.lyricColor, vm.transport::seek, import)
                } else
                    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                        Crossfade(id, label = "切换封面") { key ->
                            Cover(
                                key,
                                Modifier.size(size).clip(RoundedCornerShape(24.dp)).clickable(
                                    onClickLabel = "查看歌词"
                                ) {
                                    change(true)
                                },
                                true,
                                label = album,
                            )
                        }
                    }
            }
        }
    }
}
