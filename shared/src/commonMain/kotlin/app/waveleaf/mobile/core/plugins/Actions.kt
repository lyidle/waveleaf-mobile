package app.waveleaf.mobile.core

internal fun validPayload(kind: String, content: String): Boolean {
    val colors = content.split(',')
    return kind == "lyrics" &&
        colors.size == 8 &&
        colors.all { hex ->
            hex.length == 6 && hex.all { it in '0'..'9' || it in 'a'..'f' || it in 'A'..'F' }
        }
}

fun lyricColor(content: String, dark: Boolean, current: Boolean): Int {
    if (!validPayload("lyrics", content)) return -1
    return content.split(',')[(if (dark) 4 else 0) + (if (current) 0 else 1)].toInt(16)
}
