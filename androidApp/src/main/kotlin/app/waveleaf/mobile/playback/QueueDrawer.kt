package app.waveleaf.mobile.playback

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.AbsoluteRoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.paneTitle
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.MusicModel
import app.waveleaf.mobile.Page
import kotlin.math.abs
import kotlinx.coroutines.launch

/** One drawer for the library and the full player. Keep both screens in their own direction. */
@Composable
internal fun QueueDrawer(vm: MusicModel, content: @Composable (openQueue: () -> Unit) -> Unit) {
    val drawer = rememberDrawerState(DrawerValue.Closed)
    val focus = LocalFocusManager.current
    val scope = rememberCoroutineScope()
    var preparing by remember { mutableStateOf(false) }
    val showing = preparing || drawer.isOpen || drawer.targetValue == DrawerValue.Open
    val available = vm.now != null && (vm.page == Page.Player || vm.page == Page.Library)
    val open = {
        if (available && !showing && !drawer.isAnimationRunning) {
            focus.clearFocus()
            preparing = true
        }
    }
    val close = {
        preparing = false
        scope.launch { drawer.close() }
        Unit
    }

    LaunchedEffect(available, preparing) {
        if (!available) {
            preparing = false
            drawer.close()
        } else if (preparing) {
            try {
                // Let the first visible rows compose and center before starting the slide.
                withFrameNanos {}
                drawer.open()
            } finally {
                preparing = false
            }
        }
    }

    val direction = LocalLayoutDirection.current
    BoxWithConstraints(Modifier.fillMaxSize()) {
        val width = minOf(maxWidth * 0.88f, 412.dp)
        // Material's drawer opens from the start edge. Mirror its physics only.
        CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
            ModalNavigationDrawer(
                drawerState = drawer,
                gesturesEnabled = drawer.isOpen,
                scrimColor = MaterialTheme.colorScheme.scrim.copy(alpha = 0.36f),
                drawerContent = {
                    ModalDrawerSheet(
                        drawerState = drawer,
                        modifier = Modifier.width(width).semantics { paneTitle = "播放队列" },
                        windowInsets = WindowInsets(0),
                        drawerShape =
                            AbsoluteRoundedCornerShape(topLeft = 26.dp, bottomLeft = 26.dp),
                        drawerContainerColor = MaterialTheme.colorScheme.surface,
                    ) {
                        CompositionLocalProvider(LocalLayoutDirection provides direction) {
                            // Release the list as soon as the closing gesture settles.
                            if (showing || drawer.isAnimationRunning) {
                                QueueContents(vm, close)
                            }
                        }
                    }
                },
            ) {
                CompositionLocalProvider(LocalLayoutDirection provides direction) {
                    val touch =
                        when {
                            showing -> Modifier.clearAndSetSemantics {}
                            available -> Modifier.openQueueFromRight(open)
                            else -> Modifier
                        }
                    Box(Modifier.fillMaxSize().then(touch)) {
                        CompositionLocalProvider(LocalQueueOpen provides showing) { content(open) }
                    }
                }
            }
        }
    }
    // A drawer opened over the player, search or a subfolder owns the first Back.
    BackHandler(showing, onBack = close)
}

internal val LocalQueueOpen = compositionLocalOf { false }

// Leave the system back edge, the category strip, mini-player and timeline to their own gestures.
// A vertical scroll or a consumed event cancels the candidate immediately.
@Composable
private fun Modifier.openQueueFromRight(open: () -> Unit): Modifier {
    val latest by rememberUpdatedState(open)
    return pointerInput(Unit) {
        awaitEachGesture {
            val down = awaitFirstDown(requireUnconsumed = false)
            val edge = size.width - down.position.x
            if (
                edge !in 12.dp.toPx()..88.dp.toPx() ||
                    down.position.y !in 112.dp.toPx()..(size.height - 112.dp.toPx())
            )
                return@awaitEachGesture
            while (true) {
                val change = awaitPointerEvent().changes.singleOrNull() ?: break
                if (!change.pressed || change.id != down.id || change.isConsumed) break
                val delta = change.position - down.position
                if (abs(delta.y) > maxOf(viewConfiguration.touchSlop, abs(delta.x) * 0.6f)) break
                if (delta.x > viewConfiguration.touchSlop) break
                if (delta.x < -36.dp.toPx()) {
                    change.consume()
                    latest()
                    break
                }
            }
        }
    }
}
