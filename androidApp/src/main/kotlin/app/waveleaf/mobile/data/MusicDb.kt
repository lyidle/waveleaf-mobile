package app.waveleaf.mobile.data

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.*
import app.waveleaf.mobile.core.Song

/**
 * Audio remains at the selected URI. The database owns the catalog, playlists, history and lyrics.
 */
class MusicDb(context: Context, databaseName: String = "library.db") :
    SQLiteOpenHelper(context, databaseName, null, 2) {
    override fun onConfigure(db: SQLiteDatabase) = db.setForeignKeyConstraintsEnabled(true)

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            """CREATE TABLE song (
            id TEXT PRIMARY KEY, document TEXT NOT NULL UNIQUE, access TEXT NOT NULL,
            title TEXT NOT NULL, artist TEXT NOT NULL, album TEXT NOT NULL,
            duration INTEGER NOT NULL, favorite INTEGER NOT NULL DEFAULT 0, lyrics TEXT
        )"""
        )
        db.execSQL("CREATE INDEX access_index ON song(access)")
        installCollections(db)
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) =
        installCollections(db)

    fun all(): List<Song> =
        readableDatabase
            .rawQuery(
                "SELECT id,title,artist,album,duration,favorite FROM song ORDER BY title COLLATE NOCASE,id",
                null,
            )
            .use { rows ->
                buildList {
                    while (rows.moveToNext()) add(
                        Song(
                            rows.getString(0),
                            rows.getString(1),
                            rows.getString(2),
                            rows.getString(3),
                            rows.getLong(4),
                            rows.getInt(5) != 0,
                        )
                    )
                }
            }

    fun uses(access: String) = exists("access", access)

    fun contains(key: String) = exists("document", key)

    private fun exists(field: String, value: String): Boolean =
        readableDatabase
            .rawQuery(
                "SELECT 1 FROM song WHERE $field=? LIMIT 1",
                arrayOf(value),
            )
            .use { it.moveToFirst() }

    fun insert(song: Song, key: String, access: String): Boolean {
        val values =
            ContentValues().apply {
                put("id", song.id)
                put("uid", newIdentity())
                put("document", key)
                put("access", access)
                put("title", song.title)
                put("artist", song.artist)
                put("album", song.album)
                put("duration", song.duration)
            }
        return writableDatabase.insertWithOnConflict(
            "song",
            null,
            values,
            SQLiteDatabase.CONFLICT_IGNORE,
        ) != -1L
    }

    fun remove(song: Song): String {
        val grant =
            readableDatabase.rawQuery("SELECT access FROM song WHERE id=?", arrayOf(song.id)).use {
                check(it.moveToFirst())
                it.getString(0)
            }
        check(writableDatabase.delete("song", "id=?", arrayOf(song.id)) == 1)
        return grant
    }

    fun toggle(song: Song) {
        writableDatabase.execSQL("UPDATE song SET favorite=1-favorite WHERE id=?", arrayOf(song.id))
    }

    fun lyrics(id: String): String =
        readableDatabase.rawQuery("SELECT lyrics FROM song WHERE id=?", arrayOf(id)).use { row ->
            if (row.moveToFirst()) row.getString(0).orEmpty() else ""
        }

    fun setLyrics(id: String, text: String) {
        check(
            writableDatabase.update(
                "song",
                ContentValues().apply { put("lyrics", text) },
                "id=?",
                arrayOf(id),
            ) == 1
        )
    }
}
