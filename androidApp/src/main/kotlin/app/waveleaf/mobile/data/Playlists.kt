package app.waveleaf.mobile.data

import android.content.ContentValues
import android.database.sqlite.SQLiteDatabase
import app.waveleaf.mobile.core.CollectionRules

data class Playlist(val id: String, val name: String, val ids: List<String>)

internal fun installCollections(db: SQLiteDatabase) {
    ChangeIndex.install(db, "song")
    createFolders(db)
    createDays(db)
    db.execSQL(
        """CREATE TABLE playlist(
        uid TEXT PRIMARY KEY NOT NULL, name TEXT UNIQUE COLLATE NOCASE NOT NULL, modified INTEGER NOT NULL)"""
    )
    db.execSQL(
        """CREATE TABLE playlist_track(
        parent TEXT NOT NULL REFERENCES playlist(uid) ON DELETE CASCADE,
        track TEXT NOT NULL REFERENCES song(uid) ON DELETE CASCADE,
        position INTEGER NOT NULL, PRIMARY KEY(parent,track), UNIQUE(parent,position))"""
    )
    db.execSQL("CREATE INDEX membership ON playlist_track(track)")
    db.execSQL(
        """CREATE TABLE history(
        uid TEXT PRIMARY KEY NOT NULL REFERENCES song(uid) ON DELETE CASCADE,
        last_played INTEGER NOT NULL, plays INTEGER NOT NULL)"""
    )
    db.execSQL("CREATE INDEX recent ON history(last_played DESC)")
    // Also mark the owning playlists when a track is removed from the entire library.
    db.execSQL(
        """CREATE TRIGGER removed_song BEFORE DELETE ON song BEGIN
        UPDATE playlist SET modified=CAST((julianday('now')-2440587.5)*86400000 AS INTEGER)
          WHERE uid IN (SELECT parent FROM playlist_track WHERE track=OLD.uid); END"""
    )
    ChangeIndex.track(db, "song", "track")
    ChangeIndex.track(db, "playlist", "playlist")
    ChangeIndex.track(db, "history", "listening")
}

fun MusicDb.playlists(): List<Playlist> =
    readableDatabase
        .rawQuery(
            """SELECT p.uid,p.name,s.id FROM playlist p LEFT JOIN playlist_track t ON t.parent=p.uid
           LEFT JOIN song s ON s.uid=t.track ORDER BY p.modified DESC,p.uid,t.position""",
            null,
        )
        .use { rows ->
            val groups = linkedMapOf<String, Pair<String, MutableList<String>>>()
            while (rows.moveToNext()) {
                val list =
                    groups.getOrPut(rows.getString(0)) { rows.getString(1) to mutableListOf() }
                if (!rows.isNull(2)) list.second.add(rows.getString(2))
            }
            groups.map { (id, list) -> Playlist(id, list.first, list.second) }
        }

fun MusicDb.savePlaylist(id: String?, title: String, tracks: List<String>): String =
    writableDatabase.atomic {
        val uid = id ?: newIdentity()
        val values =
            ContentValues().apply {
                put("name", requireNotNull(CollectionRules.name(title)))
                put("modified", System.currentTimeMillis())
            }
        if (id == null) {
            values.put("uid", uid)
            insertOrThrow("playlist", null, values)
            if (tracks.isNotEmpty()) insertItems(uid, tracks.distinct(), 0)
        } else check(update("playlist", values, "uid=?", arrayOf(id)) == 1)
        uid
    }

private fun SQLiteDatabase.insertItems(id: String, ids: List<String>, start: Long) {
    compileStatement(
            """INSERT INTO playlist_track(parent,track,position)
                 SELECT ?,uid,? FROM song WHERE id=?"""
        )
        .use { add ->
            ids.forEachIndexed { i, item ->
                add.bindString(1, id)
                add.bindLong(2, start + i)
                add.bindString(3, item)
                check(add.executeInsert() != -1L)
            }
        }
}

fun MusicDb.editList(id: String, edit: (List<String>) -> List<String>): Int =
    writableDatabase.atomic {
        val old =
            rawQuery(
                    """SELECT s.id FROM playlist_track t JOIN song s ON s.uid=t.track
        WHERE t.parent=? ORDER BY t.position""",
                    arrayOf(id),
                )
                .use {
                    buildList { while (it.moveToNext()) add(it.getString(0)) }
                }
        val next = edit(old)
        if (next == old) return@atomic 0
        val values = ContentValues().apply { put("modified", System.currentTimeMillis()) }
        check(update("playlist", values, "uid=?", arrayOf(id)) == 1)
        // Appending large albums need not rewrite earlier membership rows.
        val prefix = next.size > old.size && next.subList(0, old.size) == old
        if (prefix) {
            val start =
                compileStatement(
                        "SELECT coalesce(max(position)+1,0) FROM playlist_track WHERE parent=?"
                    )
                    .use {
                        it.bindString(1, id)
                        it.simpleQueryForLong()
                    }
            insertItems(id, next.drop(old.size), start)
        } else {
            delete("playlist_track", "parent=?", arrayOf(id))
            insertItems(id, next, 0)
        }
        next.size - old.size
    }

fun MusicDb.deletePlaylist(id: String) {
    check(writableDatabase.delete("playlist", "uid=?", arrayOf(id)) == 1)
}
