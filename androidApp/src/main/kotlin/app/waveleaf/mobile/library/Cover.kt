package app.waveleaf.mobile.library

import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.*
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import app.waveleaf.mobile.data.Covers
import kotlinx.coroutines.flow.first

@Composable
fun Cover(
    id: String,
    modifier: Modifier,
    large: Boolean = false,
    medium: Boolean = false,
    label: String = id,
    portrait: Boolean = false,
    others: List<String> = emptyList(),
) {
    val app = LocalContext.current.applicationContext
    val colors = MaterialTheme.colorScheme
    key(id, large, medium, others) {
        val pixels = if (large) 640 else if (medium) 320 else 128
        val moving = LocalSongMotion.current
        val ready = remember { Covers.cached(id, pixels)?.asImageBitmap() }
        val bitmap by
            produceState(ready, moving) {
                if (value != null) return@produceState
                // Let composition cancel transient rows before any media I/O.
                if (moving?.value == true) {
                    snapshotFlow { moving.value }.first { !it }
                }
                value =
                    (Covers.get(app, id, pixels)
                            ?: others.firstNotNullOfOrNull { Covers.get(app, it, pixels) })
                        ?.asImageBitmap()
            }
        Box(
            modifier
                .clip(RoundedCornerShape(if (large) 24.dp else 11.dp))
                .background(
                    Brush.linearGradient(listOf(colors.primaryContainer, colors.surfaceVariant))
                ),
            contentAlignment = Alignment.Center,
        ) {
            val image = bitmap
            if (image != null)
                Image(image, null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
            else Sleeve(label, portrait)
        }
    }
}
