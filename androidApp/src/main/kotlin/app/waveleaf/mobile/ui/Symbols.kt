package app.waveleaf.mobile.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp

enum class Symbol(val path: String) {
    Back("M14.5,4.5L7,12L14.5,19.5"),
    Add("M5,12H19M12,5V19"),
    Search("M17,10.5A6.5,6.5 0 1,1 4,10.5A6.5,6.5 0 0,1 17,10.5M15,15L21,21"),
    Import("M4,14V19Q4,20 5,20H19Q20,20 20,19V14M12,3V15M7,10L12,15L17,10"),
    Export("M4,13V19Q4,20 5,20H19Q20,20 20,19V13M12,15V3M7,8L12,3L17,8"),
    Settings(
        "M3,7H7M11,7H21M3,17H14M18,17H21M11,7A2,2 0 1,1 7,7A2,2 0 1,1 11,7M18,17A2,2 0 1,1 14,17A2,2 0 1,1 18,17"
    ),
    More("M5,11H5.1V12H5Z M12,11H12.1V12H12Z M19,11H19.1V12H19Z"),
    Close("M6,6L18,18M18,6L6,18"),
    Check("M4,12L10,18L20,6"),
    Down("M5,9L12,16L19,9"),
    Refresh("M20,4V10H14M4,20V14H10M20,10A8,8 0 0,0 5,8M4,14A8,8 0 0,0 19,16"),
    Plugins(
        "M4,5H10V4A2.5,2.5 0 1,1 15,4V5H20V10H19A2.5,2.5 0 1,0 19,15H20V20H14V19A2.5,2.5 0 1,0 9,19V20H4Z"
    ),
    Forward("M9,5L16,12L9,19"),
    Music(
        "M9,17V6L20,3V14M9,17A3.5,3 0 1,1 2,17A3.5,3 0 1,1 9,17M20,14A3.5,3 0 1,1 13,14A3.5,3 0 1,1 20,14"
    ),
    Heart("M12,20L4,12C-2,5 7,-1 12,6C17,-1 26,5 20,12Z"),
    Play("M7,4L20,12L7,20Z"),
    Pause("M7,5H9V19H7ZM15,5H17V19H15Z"),
    Next("M5,5L16,12L5,19ZM18,5V19"),
    Previous("M19,5L8,12L19,19ZM6,5V19"),
    Queue("M3,5H21M3,11H13M3,17H11M16,12V20L22,16Z"),
}

@Composable
fun Mark(
    symbol: Symbol,
    color: Color = LocalContentColor.current,
    size: Int = 22,
    filled: Boolean = false,
) {
    val path = remember(symbol) { PathParser().parsePathString(symbol.path).toPath() }
    Canvas(Modifier.size(size.dp)) {
        scale(this.size.width / 24f, pivot = Offset.Zero) {
            if (filled) drawPath(path, color)
            else
                drawPath(
                    path,
                    color,
                    style = Stroke(1.85f, cap = StrokeCap.Round, join = StrokeJoin.Round),
                )
        }
    }
}

@Composable
fun Action(icon: Symbol, label: String, enabled: Boolean = true, onClick: () -> Unit) {
    IconButton(onClick, Modifier.semantics { contentDescription = label }, enabled = enabled) {
        Mark(icon)
    }
}
