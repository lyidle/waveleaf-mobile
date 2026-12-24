package app.waveleaf.mobile.data

import android.content.Context
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.update

data class Played(val id: String, val plays: Long, val time: Long)

/** A started track is recorded by the service, including background queue changes. */
class Listening(context: Context) {
    private val library = MusicDb(context.applicationContext)
    private val jobs = CoroutineScope(SupervisorJob() + Dispatchers.IO.limitedParallelism(1))
    private var current: String? = null

    fun started(id: String) {
        if (id.isBlank() || id == current) return
        current = id
        val time = System.currentTimeMillis()
        val today = java.time.LocalDate.now()
        jobs.launch {
            try {
                val recorded =
                    library.writableDatabase.atomic {
                        val uid =
                            rawQuery("SELECT uid FROM song WHERE id=?", arrayOf(id)).use {
                                if (it.moveToFirst()) it.getString(0) else return@atomic false
                            }
                        execSQL(
                            """INSERT OR REPLACE INTO history(uid,last_played,plays)
                        VALUES(?,?,coalesce((SELECT plays FROM history WHERE uid=?),0)+1)""",
                            arrayOf(uid, time, uid),
                        )
                        countDay(uid, today)
                        true
                    }
                if (recorded) version.update { it + 1 }
            } catch (_: android.database.sqlite.SQLiteException) {
                // Playback must remain available when there is no free space for history.
            }
        }
    }

    fun finished() {
        current = null
    }

    fun close() {
        jobs.launch { library.close() }.invokeOnCompletion { jobs.cancel() }
    }

    companion object {
        internal val version = MutableStateFlow(0L)
    }
}

fun MusicDb.history(): List<Played> =
    readableDatabase
        .rawQuery(
            """SELECT s.id,h.plays,h.last_played FROM history h
        JOIN song s ON s.uid=h.uid ORDER BY h.last_played DESC,h.rowid DESC LIMIT 100""",
            null,
        )
        .use {
            buildList {
                while (it.moveToNext()) add(Played(it.getString(0), it.getLong(1), it.getLong(2)))
            }
        }
