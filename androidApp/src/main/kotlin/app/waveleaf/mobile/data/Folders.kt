package app.waveleaf.mobile.data

import android.database.sqlite.SQLiteDatabase

/** The provider ID is local-only. Display names are not identifiers. */
internal data class SourceFolder(val key: String, val name: String)

data class MusicFolder(val key: String, val title: String, val ids: List<String>)

internal fun createFolders(db: SQLiteDatabase) {
    db.execSQL(
        """CREATE TABLE local_source(
        track TEXT PRIMARY KEY NOT NULL REFERENCES song(uid) ON DELETE CASCADE,
        folder TEXT NOT NULL, title TEXT NOT NULL)"""
    )
}

internal fun SQLiteDatabase.rememberFolder(document: String, origin: SourceFolder) {
    execSQL(
        """INSERT OR REPLACE INTO local_source(track,folder,title)
        SELECT uid,?,? FROM song WHERE document=?""",
        arrayOf(origin.key, origin.name, document),
    )
}

fun MusicDb.folders(): List<MusicFolder> =
    readableDatabase
        .rawQuery(
            """SELECT s.id,f.folder,f.title FROM song s LEFT JOIN local_source f ON f.track=s.uid
           ORDER BY f.title IS NULL,f.title COLLATE NOCASE,s.title COLLATE NOCASE,s.id""",
            null,
        )
        .use { rows ->
            val names = linkedMapOf<String, String>()
            val byFolder = mutableMapOf<String, MutableList<String>>()
            while (rows.moveToNext()) {
                val key = rows.getString(1) ?: "unfiled"
                names[key] = rows.getString(2) ?: "未归类"
                byFolder.getOrPut(key) { mutableListOf() }.add(rows.getString(0))
            }
            names.map { (key, title) -> MusicFolder(key, title, byFolder.getValue(key)) }
        }
