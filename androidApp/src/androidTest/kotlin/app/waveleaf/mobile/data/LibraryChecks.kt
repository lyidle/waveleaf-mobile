package app.waveleaf.mobile.data

import android.app.Activity
import android.app.Instrumentation
import android.database.sqlite.SQLiteDatabase
import android.os.Bundle
import app.waveleaf.mobile.core.*
import app.waveleaf.mobile.library.initialFor
import java.io.*
import java.util.UUID
import java.util.zip.ZipInputStream
import org.json.JSONObject

/** Run with android-qa on the isolated development emulator, never against the user's library. */
class LibraryChecks : Instrumentation() {
    override fun onCreate(arguments: Bundle?) {
        super.onCreate(arguments)
        start()
    }

    private fun withDatabase(name: String, block: (MusicDb) -> Unit) {
        val db = MusicDb(targetContext, name)
        try {
            block(db)
        } finally {
            db.close()
        }
    }

    override fun onStart() {
        val name = "check-${UUID.randomUUID()}.db"
        val results = Bundle()
        val outcome = runCatching {
            check(targetContext.packageName.endsWith(".dev"))
            val names = listOf("星光", "晚风", "微光", "爱", "潮声", "云", "山", "白昼")
            val sample = List(32) { Song(it.toString(), names[it % 8], "", "", 0L, false) }
            val jumps = TitleIndex.group(sample, ::initialFor).jumps
            check(jumps.map { it.label } == listOf("A", "B", "C", "S", "W", "X", "Y")) { jumps }
            check(jumps.map { it.position } == listOf(0, 4, 8, 12, 16, 24, 28)) { jumps }
            withDatabase(name) { db -> verify(db) }
            withDatabase(name) { db ->
                check(db.readableDatabase.value("PRAGMA integrity_check") == "ok")
                db.readableDatabase.rawQuery("PRAGMA foreign_key_check", null).use {
                    check(!it.moveToFirst())
                }
                check(
                    db.readableDatabase
                        .value("SELECT count(*) FROM changes WHERE removed=1")
                        .toInt() > 0
                )
            }
            check(targetContext.deleteDatabase(name))
        }
        results.putString(
            "library_checks",
            outcome.exceptionOrNull()?.stackTraceToString()?.take(2000) ?: "passed",
        )
        finish(if (outcome.isSuccess) Activity.RESULT_OK else Activity.RESULT_CANCELED, results)
    }

    private fun SQLiteDatabase.value(sql: String) =
        compileStatement(sql).use { it.simpleQueryForString() }

    private fun archive(db: MusicDb): Pair<JSONObject, Map<String, String>> {
        val bytes = ByteArrayOutputStream()
        db.exportLibrary(bytes)
        val parts = linkedMapOf<String, String>()
        ZipInputStream(ByteArrayInputStream(bytes.toByteArray())).use { zip ->
            while (true) {
                val part = zip.nextEntry ?: break
                check(!part.name.startsWith("/") && ".." !in part.name.split('/'))
                check(parts.put(part.name, zip.readBytes().decodeToString()) == null)
            }
        }
        val manifest = JSONObject(parts.getValue("library.json"))
        check(manifest.getString("format") == "waveleaf.library" && manifest.getInt("version") == 1)
        val sql = db.readableDatabase
        check(manifest.getString("libraryId") == sql.value("SELECT id FROM library_identity"))
        check(
            manifest.getLong("revision") == sql.value("SELECT MAX(revision) FROM changes").toLong()
        )
        return manifest to parts
    }

    private fun verify(db: MusicDb) {
        val sql = db.writableDatabase
        val songs =
            (1..4).map { Song("content://test/file$it", "同名", "歌手", "专辑", 1000L * it, false) }
        val ids = songs.map { it.id }
        songs.forEachIndexed { index, song ->
            check(db.insert(song, song.id, "content://internal/device-access"))
            check(!db.insert(song, song.id, "content://duplicate"))
            if (index != 0)
                sql.rememberFolder(song.id, SourceFolder("content://test/group${index%2}", "同名"))
        }
        check(db.folders().size == 3)
        val list = db.savePlaylist(null, "起点", ids.take(2))
        check(db.editList(list) { PlaylistOrder.append(it, ids) } == 2)
        check(db.editList(list) { PlaylistOrder.append(it, ids) } == 0)
        db.savePlaylist(list, "终点", emptyList())
        db.editList(list) { PlaylistOrder.move(it, ids[0], 1) }
        val ordered = db.playlists().single().ids
        check(ordered == listOf(ids[1], ids[0], ids[2], ids[3]))
        val before = sql.value("SELECT max(revision) FROM changes")
        check(runCatching { db.editList(list) { it + "missing" } }.isFailure)
        check(
            db.playlists().single().ids == ordered &&
                sql.value("SELECT max(revision) FROM changes") == before
        )
        db.toggle(songs.first())
        val lyrics = "[00:01]测试文本\r\n"
        db.setLyrics(ids[0], lyrics)
        db.setLyrics(ids[1], lyrics)
        val today = java.time.LocalDate.of(2024, 12, 31)
        val uid = sql.value("SELECT uid FROM song ORDER BY id LIMIT 1")
        listOf(0L, 0L, 6L, 7L, 29L, 30L, 365L, 366L).reversed().forEach {
            sql.countDay(uid, today.minusDays(it))
        }
        sql.execSQL("INSERT INTO history VALUES(?,10,8)", arrayOf(uid))
        check(db.history().single().id == ids[0])
        check(db.statistics(Period.Week, today).total == 3L)
        check(db.statistics(Period.Month, today).total == 5L)
        check(db.statistics(Period.Year, today).total == 7L)
        check(db.statistics(Period.All, today).total == 8L)
        val (json, parts) = archive(db)
        check(parts.size == 3 && parts.values.count { it == lyrics } == 2)
        check(!json.toString().contains("content:"))
        val tracks = json.getJSONArray("tracks")
        val exported = json.getJSONArray("playlists").getJSONObject(0)
        check(exported.getString("id") == list && exported.getString("name") == "终点")
        val members = exported.getJSONArray("tracks")
        check(members.length() == 4 && members.getString(1) == uid)
        check(
            (0..3)
                .map { tracks.getJSONObject(it) }
                .single { it.getString("id") == uid }
                .getBoolean("favorite")
        )
        db.remove(songs.first())
        check(db.playlists().single().ids == ordered - ids.first())
        check(db.history().isEmpty() && db.statistics(Period.All).total == 0L)
        db.deletePlaylist(list)
        check(db.all().size == 3 && db.playlists().isEmpty())
        check(sql.value("SELECT count(*) FROM changes WHERE removed=1") == "3")
    }
}
