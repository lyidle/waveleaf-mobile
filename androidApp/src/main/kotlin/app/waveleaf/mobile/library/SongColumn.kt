package app.waveleaf.mobile.library

import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.State
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Modifier
import app.waveleaf.mobile.ui.edgeScrollbar

/** Share the current viewport so rows that fly past do not open audio files. */
internal val LocalSongMotion = staticCompositionLocalOf<State<Boolean>?> { null }

@Composable
internal fun SongColumn(
    state: LazyListState,
    contentPadding: PaddingValues,
    scrubbing: State<Boolean>? = null,
    content: LazyListScope.() -> Unit,
) {
    // Index scrubs request positions directly, outside the list scroll gesture.
    val moving =
        remember(state, scrubbing) {
            derivedStateOf { state.isScrollInProgress || scrubbing?.value == true }
        }
    CompositionLocalProvider(LocalSongMotion provides moving) {
        LazyColumn(
            Modifier.fillMaxSize().edgeScrollbar(state),
            state = state,
            contentPadding = contentPadding,
            content = content,
        )
    }
}
