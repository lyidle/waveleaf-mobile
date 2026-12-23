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
import app.waveleaf.mobile.ui.*

@Composable
fun Cover(id: String, modifier: Modifier, large: Boolean = false) {
    val app = LocalContext.current.applicationContext
    val colors = MaterialTheme.colorScheme
    key(id, large) {
        val bitmap by
            produceState<ImageBitmap?>(null) {
                value = Covers.get(app, id, if (large) 640 else 128)?.asImageBitmap()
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
            else Mark(Symbol.Music, colors.primary, if (large) 68 else 22)
        }
    }
}
