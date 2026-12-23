package app.waveleaf.mobile.data

import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract

private const val READ = Intent.FLAG_GRANT_READ_URI_PERMISSION

/** The same SAF document may be selected alone or through one of several ancestor trees. */
internal fun documentKey(uri: Uri): String {
    val segments = uri.pathSegments
    val doc =
        when {
            segments.size == 2 && segments[0] == "document" -> segments[1]
            segments.size == 4 && segments[0] == "tree" && segments[2] == "document" -> segments[3]
            else -> return uri.toString()
        }
    return DocumentsContract.buildDocumentUri(requireNotNull(uri.authority), doc).toString()
}

/** Only grants held by the music library are touched. Never delete the user's audio. */
internal class LibraryAccess(private val resolver: ContentResolver, private val db: MusicDb) {
    suspend fun <T> keep(uri: Uri, action: suspend () -> T): T {
        require(uri.scheme == ContentResolver.SCHEME_CONTENT)
        resolver.takePersistableUriPermission(uri, READ)
        return try {
            action()
        } finally {
            releaseUnused(uri)
        }
    }

    fun releaseUnused(uri: Uri) {
        if (db.uses(uri.toString())) return
        try {
            resolver.releasePersistableUriPermission(uri, READ)
        } catch (_: SecurityException) {
            /* The provider revoked this grant already. */
        }
    }
}
