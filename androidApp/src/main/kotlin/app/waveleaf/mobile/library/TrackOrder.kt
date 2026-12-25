package app.waveleaf.mobile.library

import android.icu.text.AlphabeticIndex
import androidx.compose.runtime.*
import app.waveleaf.mobile.core.Song
import app.waveleaf.mobile.core.TitleIndex
import java.util.Locale
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

internal enum class Order(val label: String) {
    Name("歌曲名"),
    Artist("歌手"),
    Album("专辑"),
    Duration("时长"),
}

private val alphabet by lazy {
    AlphabeticIndex<Unit>(Locale.SIMPLIFIED_CHINESE).buildImmutableIndex()
}

internal fun initialFor(char: Char): Char? {
    val bucket = alphabet.getBucketIndex(char.toString())
    return alphabet.getBucket(bucket)?.label?.singleOrNull()
}

@Composable
internal fun orderedTracks(
    source: List<Song>,
    order: Order,
    fixed: Boolean,
    titles: TitleIndex,
): TitleIndex? {
    if (!fixed && order == Order.Name && source === titles.rows) return titles
    if (fixed || (order == Order.Name && source.size < TitleIndex.MINIMUM)) {
        return remember(source) { TitleIndex(source) }
    }
    var result by remember(source) { mutableStateOf<TitleIndex?>(null) }
    LaunchedEffect(source, order) {
        result =
            withContext(Dispatchers.Default) {
                when (order) {
                    Order.Name -> TitleIndex.group(source, ::initialFor)
                    Order.Duration -> TitleIndex(source.sortedByDescending { it.duration })
                    Order.Album -> TitleIndex(source.sortedBy { it.album.lowercase() })
                    Order.Artist -> TitleIndex(source.sortedBy { it.artist.lowercase() })
                }
            }
    }
    return result
}
