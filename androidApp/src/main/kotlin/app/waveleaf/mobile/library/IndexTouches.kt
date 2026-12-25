package app.waveleaf.mobile.library

import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.ui.input.pointer.PointerInputScope
import kotlin.math.abs

/** A tap scrolls once on release. A scrub follows the finger without queuing animations. */
internal suspend fun PointerInputScope.followIndex(
    count: Int,
    select: (Int) -> Unit,
    scrub: (Int) -> Unit,
) {
    awaitEachGesture {
        val down = awaitFirstDown()
        down.consume()
        val height = size.height.coerceAtLeast(1).toFloat()
        fun slot(y: Float) = (y / height * count).toInt().coerceIn(0, count - 1)
        val slop = minOf(viewConfiguration.touchSlop, height / count * .55f)
        var last = -1
        try {
            while (true) {
                val change = awaitPointerEvent().changes.singleOrNull() ?: break
                if (change.id != down.id || change.isConsumed) break
                change.consume()
                if (!change.pressed) {
                    if (last < 0) select(slot(down.position.y))
                    break
                }
                if (last < 0 && abs(change.position.y - down.position.y) < slop) continue
                val current = slot(change.position.y)
                if (current != last) {
                    last = current
                    scrub(current)
                }
            }
        } finally {
            if (last >= 0) scrub(-1)
        }
    }
}
