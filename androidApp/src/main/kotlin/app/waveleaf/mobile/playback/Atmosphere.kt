package app.waveleaf.mobile.playback

import android.graphics.Bitmap
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.tween
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.*
import androidx.compose.ui.graphics.*
import androidx.compose.ui.platform.LocalContext
import app.waveleaf.mobile.data.Covers
import app.waveleaf.mobile.library.sleeveTone

/** Sample a small cached thumbnail once per track. No full-screen bitmap or ongoing blur. */
private fun accent(bitmap: Bitmap): Color? {
    var best: Color? = null
    var score = 0f
    for (y in 1..5) for (x in 1..5) {
        val color = Color(bitmap.getPixel(bitmap.width * x / 6, bitmap.height * y / 6))
        val range =
            maxOf(color.red, color.green, color.blue) - minOf(color.red, color.green, color.blue)
        if (color.alpha > 0.6f && range > score) {
            best = color
            score = range
        }
    }
    return best
}

@Composable
internal fun playerBackground(id: String, album: String): Brush {
    val app = LocalContext.current.applicationContext
    val tone by
        produceState<Color?>(null, id) {
            value = Covers.get(app, id, 128)?.let(::accent)
        }
    val colors = MaterialTheme.colorScheme
    val tint by animateColorAsState(tone ?: sleeveTone(album), tween(360), label = "封面色")
    return remember(tint, colors.background) {
        Brush.verticalGradient(
            listOf(
                lerp(colors.background, tint, 0.16f),
                lerp(colors.background, tint, 0.06f),
                colors.background,
            )
        )
    }
}
