package app.waveleaf.mobile.data

import app.waveleaf.mobile.core.ExportNames
import java.io.OutputStream

/**
 * Audio and document grants stay on the device. No external URI is required to read this archive.
 */
fun MusicDb.exportLibrary(out: OutputStream) = readableDatabase.atomic {
    val db = this
    val names = ExportNames()
    val lyrics = mutableMapOf<String, String>()
    writeArchive(out) {
        db.rawQuery(
                "SELECT uid,title,artist,lyrics FROM song WHERE length(lyrics)>0 ORDER BY uid",
                null,
            )
            .use { rows ->
                while (rows.moveToNext()) {
                    val path =
                        "歌词/" +
                            names.take(
                                java.text.Normalizer.normalize(
                                    rows.getString(1) + " - " + rows.getString(2),
                                    java.text.Normalizer.Form.NFC,
                                ),
                                "lrc",
                            )
                    lyrics[rows.getString(0)] = path
                    text(path, rows.getString(3))
                }
            }
        manifest(db, "waveleaf") {
            name("tracks").beginArray()
            db.rawQuery(
                    "SELECT uid,title,artist,album,duration,favorite FROM song ORDER BY uid",
                    null,
                )
                .use { rows ->
                    while (rows.moveToNext()) {
                        beginObject()
                        name("id").value(rows.getString(0))
                        name("title").value(rows.getString(1))
                        name("artist").value(rows.getString(2))
                        name("album").value(rows.getString(3))
                        name("durationMs").value(rows.getLong(4))
                        name("favorite").value(rows.getInt(5) != 0)
                        lyrics[rows.getString(0)]?.let { name("lyricsFile").value(it) }
                        endObject()
                    }
                }
            endArray()
            name("playlists").beginArray()
            db.rawQuery("SELECT uid,name,modified FROM playlist ORDER BY modified DESC,uid", null)
                .use { rows ->
                    while (rows.moveToNext()) {
                        val uid = rows.getString(0)
                        beginObject()
                        name("id").value(uid)
                        name("name").value(rows.getString(1))
                        name("modifiedAt").value(rows.getLong(2))
                        name("tracks").beginArray()
                        db.rawQuery(
                                "SELECT track FROM playlist_track WHERE parent=? ORDER BY position",
                                arrayOf(uid),
                            )
                            .use { items ->
                                while (items.moveToNext()) value(items.getString(0))
                            }
                        endArray()
                        endObject()
                    }
                }
            endArray()
        }
    }
}
