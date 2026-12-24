package app.waveleaf.mobile.library

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.Stroke

/** A small static sleeve, keyed by album across all cover sizes. No generated bitmaps. */
private val inks =
    listOf(
        0xff285b76 to 0xff90c1bb,
        0xff693659 to 0xffef997e,
        0xff374888 to 0xffb2b1ed,
        0xff293656 to 0xff75a7d3,
        0xffb54f45 to 0xfff4b890,
        0xff715665 to 0xffdfad8b,
        0xff23665e to 0xffb7db91,
        0xff6f4686 to 0xffdf8db8,
        0xff795127 to 0xfff2c962,
    )

private fun colors(label: String) = inks[(label.hashCode() and Int.MAX_VALUE) % inks.size]

internal fun sleeveTone(label: String) = Color(colors(label).first)

@Composable
internal fun Sleeve(label: String, portrait: Boolean) {
    val pair = remember(label) { colors(label) }
    val tint = Color(pair.first)
    val light = Color(pair.second)
    val background = remember(pair) { Brush.linearGradient(listOf(light, tint)) }
    val seed = label.hashCode() and Int.MAX_VALUE
    Canvas(Modifier.fillMaxSize()) {
        val edge = size.minDimension
        drawRect(background)
        if (portrait) {
            drawCircle(
                Color.White.copy(alpha = .16f),
                edge * .45f,
                Offset(edge * .55f, edge * .32f),
            )
            drawCircle(Color.White.copy(alpha = .84f), edge * .17f, Offset(edge * .5f, edge * .39f))
            drawCircle(Color.White.copy(alpha = .84f), edge * .38f, Offset(edge * .5f, edge * .99f))
        } else {
            val center =
                Offset(edge * (.48f + (seed % 17) / 100f), edge * (.4f + (seed % 21) / 100f))
            val radius = edge * .37f
            drawCircle(
                tint.copy(alpha = .24f),
                radius + edge * .024f,
                center.copy(y = center.y + edge * .02f),
            )
            drawCircle(Color(0xff172139).copy(alpha = .82f), radius, center)
            val lines = if (edge > 220f) 12 else 5
            for (i in 0 until lines) {
                val at = radius * (.46f + .51f * i / lines)
                drawCircle(
                    light.copy(alpha = .31f),
                    at,
                    center,
                    style = Stroke((edge * .0035f).coerceAtLeast(1f)),
                )
            }
            drawCircle(light, edge * .14f, center)
            drawCircle(tint, edge * .042f, center)
            drawCircle(Color.White.copy(alpha = .8f), edge * .017f, center)
            drawLine(
                Color.White.copy(alpha = .82f),
                Offset(edge * .1f, edge * .1f),
                Offset(edge * (.24f + (seed % 15) / 100f), edge * .1f),
                edge * .017f,
            )
        }
    }
}
