package app.waveleaf.mobile

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.data.Covers
import app.waveleaf.mobile.library.Library
import app.waveleaf.mobile.playback.PlayerPage
import app.waveleaf.mobile.playback.QueueDrawer
import app.waveleaf.mobile.plugins.PluginPage
import app.waveleaf.mobile.ui.*

class MainActivity : ComponentActivity() {
    private val model by viewModels<MusicModel>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent { WaveLeaf(model) }
    }

    override fun onStop() {
        model.transport.save()
        Covers.trim()
        super.onStop()
    }
}

@Composable
private fun WaveLeaf(vm: MusicModel) {
    val mode = rememberMode()
    val snackbar = remember { SnackbarHostState() }
    LaunchedEffect(vm.message) {
        val text = vm.message ?: return@LaunchedEffect
        snackbar.showSnackbar(text)
        vm.message = null
    }
    NativeTheme(mode.intValue) {
        Box(Modifier.fillMaxSize()) {
            QueueDrawer(vm) { openQueue ->
                Pages(vm.page, Page.Library) { page ->
                    when (page) {
                        Page.Library -> Library(vm, openQueue)
                        Page.Player -> PlayerPage(vm, openQueue)
                        Page.Settings ->
                            Preferences(
                                mode,
                                { vm.page = Page.Library },
                                { vm.page = Page.Plugins },
                                { vm.page = Page.License },
                            ) {
                                Panel {
                                    FontChoice(FontTarget.Lyrics)
                                    HorizontalDivider()
                                    Text("歌词配色")
                                    Secondary(if (vm.lyricColor.isBlank()) "默认配色" else "已应用插件配色")
                                    if (vm.lyricColor.isNotBlank())
                                        TextButton({ vm.palette("") }) { Text("恢复默认") }
                                }
                            }
                        Page.License -> LicensePage { vm.page = Page.Settings }
                        Page.Plugins ->
                            PluginPage({ vm.page = Page.Settings }, { vm.palette(it.content) })
                    }
                }
            }
            val inset =
                when {
                    vm.page == Page.Player -> 96.dp
                    vm.page == Page.Library && vm.now != null -> 92.dp
                    else -> 0.dp
                }
            SnackbarHost(snackbar, Modifier.align(Alignment.BottomCenter).padding(bottom = inset))
        }
    }
}
