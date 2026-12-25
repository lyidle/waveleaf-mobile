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
    SelectRows("M3,6L5,8L9,4M3,16L5,18L9,14M12,6H21M12,16H21"),
    Locate(
        "M20,12A8,8 0 1,1 4,12A8,8 0 1,1 20,12M12,2V6M12,18V22M2,12H6M18,12H22M13.5,12A1.5,1.5 0 1,1 10.5,12A1.5,1.5 0 1,1 13.5,12"
    ),
    MinusCircle("M21,12A9,9 0 1,1 3,12A9,9 0 1,1 21,12M8,12H16"),
    Stats("M4,19V11M10,19V5M16,19V8M21,19V13"),
    PlusList("M3,6H20M3,12H12M3,18H10M17,12V21M13,16H21"),
    Disc("M21,12A9,9 0 1,1 3,12A9,9 0 1,1 21,12 M15,12A3,3 0 1,1 9,12A3,3 0 1,1 15,12 M7,9L9,7"),
    Artist("M16,8A4,4 0 1,1 8,8A4,4 0 1,1 16,8M4,20Q5,14 12,14Q19,14 20,20"),
    Up("M5,15L12,8L19,15"),
    Loop("M4,11V8Q4,6 6,6H20M17,3L20,6L17,9M20,13V16Q20,18 18,18H4M7,15L4,18L7,21"),
    RepeatOne(
        "M3,12V9Q3,6 6,6H20M17,3L20,6L17,9M21,12V15Q21,18 18,18H4M7,15L4,18L7,21M11,11L13,10V14"
    ),
    Shuffle(
        "M3,6H5C11,6 12,18 17,18H21M18,15L21,18L18,21M3,18H5Q8,18 10,15M14,9Q16,6 18,6H21M18,3L21,6L18,9"
    ),
    Order("M3,6H15M3,12H11M3,18H15M17,10L21,14L17,18M12,14H21"),
    Grid("M4,4H10V10H4ZM14,4H20V10H14ZM4,14H10V20H4ZM14,14H20V20H14Z"),
    ListView("M8,5H21M8,12H21M8,19H21M3,5H3.5M3,12H3.5M3,19H3.5"),
    Folder("M3,6Q3,4 5,4H10L13,7H20Q21,7 21,9V18Q21,20 19,20H5Q3,20 3,18Z"),
    Rename("M4,16L16,4Q18,2 20,4Q22,6 20,8L8,20L3,21ZM14,6L18,10M13,20H21"),
    Sort("M4,6H15M4,11H12M4,16H9M17,11V21M13,17L17,21L21,17"),
    Copy("M8,8H20V21H8ZM15,5V3H4V16H5"),
    Clock("M21,12A9,9 0 1,1 3,12A9,9 0 1,1 21,12M12,7V12L15,14"),
    Trash("M4,6H20M9,6V3H15V6M6,6L7,20H17L18,6M10,10V16M14,10V16"),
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
    Info("M21,12A9,9 0 1,1 3,12A9,9 0 1,1 21,12M12,11V16M12,7.5V7.7"),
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
