package app.waveleaf.mobile.data

import android.content.*
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document.*
import android.provider.OpenableColumns
import androidx.core.net.toUri
import app.waveleaf.mobile.core.*
import kotlinx.coroutines.*

private val extensions = setOf("mp3", "flac", "aac", "m4a", "wav", "ogg", "opus", "oga")
private val String.audio
    get() = substringAfterLast('.', "").lowercase() in extensions

class Importer(private val context: Context, private val db: MusicDb) {
    private val resolver = context.contentResolver
    private val access = LibraryAccess(resolver, db)

    fun remove(song: Song) {
        access.releaseUnused(db.remove(song).toUri())
    }

    private fun readSong(uri: Uri, name: String): Song {
        val meta = MediaMetadataRetriever()
        try {
            meta.setDataSource(context, uri)
            require(meta.extractMetadata(MediaMetadataRetriever.METADATA_KEY_HAS_AUDIO) == "yes")
            fun tag(key: Int) = meta.extractMetadata(key)?.trim()?.take(240).orEmpty()
            val title = tag(MediaMetadataRetriever.METADATA_KEY_TITLE)
            val artist = tag(MediaMetadataRetriever.METADATA_KEY_ARTIST)
            val album = tag(MediaMetadataRetriever.METADATA_KEY_ALBUM)
            val info =
                if (
                    name.endsWith(".wav", true) &&
                        (title.isBlank() || artist.isBlank() || album.isBlank())
                )
                    resolver.waveInfo(uri)
                else emptyMap()
            return Song(
                uri.toString(),
                title
                    .ifBlank { info["INAM"].orEmpty() }
                    .ifBlank { name.substringBeforeLast('.').ifBlank { "未知歌曲" } },
                artist.ifBlank { info["IART"] ?: "未知歌手" },
                album.ifBlank { info["IPRD"] ?: "未知专辑" },
                tag(MediaMetadataRetriever.METADATA_KEY_DURATION).toLongOrNull() ?: 0L,
                false,
            )
        } finally {
            meta.release()
        }
    }

    suspend fun files(uris: List<Uri>): String {
        var added = 0
        for (uri in uris.distinct()) {
            currentCoroutineContext().ensureActive()
            runCatching {
                val key = documentKey(uri)
                if (db.contains(key)) {
                    if (db.uses(uri.toString())) access.keep(uri) {}
                    return@runCatching
                }
                val name =
                    resolver
                        .query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                        ?.use {
                            if (it.moveToFirst()) it.getString(0) else ""
                        }
                        .orEmpty()
                val song = readSong(uri, name)
                access.keep(uri) {
                    if (db.insert(song, key, uri.toString())) added++
                }
            }
        }
        return summary(added, uris.size)
    }

    suspend fun folder(tree: Uri): String = access.keep(tree) { scan(tree) }

    private suspend fun scan(tree: Uri): String {
        val stack = ArrayDeque<Pair<String, String>>()
        val seen = mutableSetOf<String>()
        val root = DocumentsContract.getTreeDocumentId(tree)
        val rootUri = DocumentsContract.buildDocumentUriUsingTree(tree, root)
        val rootName = runCatching {
            resolver.query(rootUri, arrayOf(COLUMN_DISPLAY_NAME), null, null, null)?.use {
                if (it.moveToFirst()) it.getString(0) else null
            }
        }
            .getOrNull()
            .orEmpty()
            .ifBlank { "本地音乐" }
        stack.add(root to rootName)
        var total = 0
        var added = 0
        while (stack.isNotEmpty()) {
            currentCoroutineContext().ensureActive()
            val (id, label) = stack.removeLast()
            val origin =
                SourceFolder(
                    documentKey(DocumentsContract.buildDocumentUriUsingTree(tree, id)),
                    label.take(240),
                )
            if (!seen.add(id)) continue
            val directory = DocumentsContract.buildChildDocumentsUriUsingTree(tree, id)
            val audio = mutableMapOf<String, Uri>()
            val lyrics = mutableMapOf<String, Uri>()
            resolver
                .query(
                    directory,
                    arrayOf(COLUMN_DOCUMENT_ID, COLUMN_DISPLAY_NAME, COLUMN_MIME_TYPE),
                    null,
                    null,
                    null,
                )
                ?.use { cursor ->
                    while (cursor.moveToNext()) {
                        val key = cursor.getString(0)
                        val name = cursor.getString(1).orEmpty()
                        val mime = cursor.getString(2).orEmpty()
                        val uri = DocumentsContract.buildDocumentUriUsingTree(tree, key)
                        when {
                            mime == MIME_TYPE_DIR -> stack.add(key to name.ifBlank { label })
                            name.audio || mime.startsWith("audio/") -> audio[name] = uri
                            name.endsWith(".lrc", true) ->
                                lyrics[name.substringBeforeLast('.')] = uri
                        }
                    }
                }
            for ((name, uri) in audio) {
                currentCoroutineContext().ensureActive()
                total++
                val key = documentKey(uri)
                if (db.contains(key)) {
                    db.writableDatabase.rememberFolder(key, origin)
                    continue
                }
                val song = runCatching { readSong(uri, name) }.getOrNull() ?: continue
                val inserted =
                    db.writableDatabase.atomic {
                        db.insert(song, key, tree.toString()).also {
                            if (it) rememberFolder(key, origin)
                        }
                    }
                if (!inserted) continue
                added++
                lyrics[name.substringBeforeLast('.')]?.let { file ->
                    runCatching { db.setLyrics(song.id, resolver.readTextFile(file, LYRIC_LIMIT)) }
                }
            }
        }
        return summary(added, total)
    }

    private fun summary(added: Int, total: Int): String =
        if (total == 0) "没有找到可导入的音乐"
        else
            "已添加 " +
                added +
                " 首" +
                if (total > added) "，跳过重复或不可用的 " + (total - added) + " 首" else ""
}
