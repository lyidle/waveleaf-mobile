package app.waveleaf.mobile.data

import android.content.Context
import android.graphics.*
import android.media.MediaMetadataRetriever
import android.util.LruCache
import androidx.core.net.toUri
import kotlinx.coroutines.*

/** Decode only visible covers and keep a small, byte-counted cache. */
object Covers {
    private val cache =
        object : LruCache<String, Bitmap>(4 * 1024 * 1024) {
            override fun sizeOf(key: String, value: Bitmap) = value.allocationByteCount
        }
    private val missing = LruCache<String, Boolean>(200)
    private val decoder = Dispatchers.IO.limitedParallelism(2)

    fun cached(id: String, width: Int) = cache.get("$width:$id")

    suspend fun get(context: Context, id: String, width: Int): Bitmap? {
        cached(id, width)?.let {
            return it
        }
        if (missing.get(id) == true) return null
        return withContext(decoder) {
            val key = "$width:$id"
            cache.get(key)?.let {
                return@withContext it
            }
            if (missing.get(id) == true) return@withContext null
            val meta = MediaMetadataRetriever()
            try {
                meta.setDataSource(context, id.toUri())
                val data = meta.embeddedPicture
                if (data == null) {
                    missing.put(id, true)
                    return@withContext null
                }
                val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeByteArray(data, 0, data.size, bounds)
                val size = maxOf(bounds.outWidth, bounds.outHeight)
                val options = BitmapFactory.Options()
                while (size / options.inSampleSize.coerceAtLeast(1) > width * 2) {
                    options.inSampleSize = options.inSampleSize.coerceAtLeast(1) * 2
                }
                BitmapFactory.decodeByteArray(data, 0, data.size, options)?.also {
                    cache.put(key, it)
                }
            } catch (_: Exception) {
                null
            } finally {
                meta.release()
            }
        }
    }

    fun trim() {
        cache.evictAll()
        missing.evictAll()
    }
}
