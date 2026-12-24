package app.waveleaf.mobile.data

import android.database.sqlite.SQLiteDatabase
import java.time.LocalDate

enum class Period(val label: String) {
    Week("近 7 天"),
    Month("近 30 天"),
    Year("今年"),
    All("全部");

    fun start(today: LocalDate): LocalDate? =
        when (this) {
            Week -> today.minusDays(6)
            Month -> today.minusDays(29)
            Year -> today.withDayOfYear(1)
            All -> null
        }
}

data class TopTrack(val id: String, val plays: Long)

data class Statistics(
    val total: Long,
    val tracks: Int,
    val artists: Int,
    val albums: Int,
    val top: List<TopTrack>,
)

internal fun createDays(db: SQLiteDatabase) {
    db.execSQL(
        """CREATE TABLE daily(
        day INTEGER NOT NULL, track TEXT NOT NULL REFERENCES song(uid) ON DELETE CASCADE,
        plays INTEGER NOT NULL, PRIMARY KEY(day,track)) WITHOUT ROWID"""
    )
    db.execSQL("CREATE INDEX days_by_track ON daily(track)")
}

/** Local calendar days, counted at playback start. Historical totals remain in history. */
internal fun SQLiteDatabase.countDay(uid: String, today: LocalDate) {
    val day = today.toEpochDay()
    execSQL(
        """INSERT OR REPLACE INTO daily(day,track,plays)
        VALUES (?,?,coalesce((SELECT plays FROM daily WHERE day=? AND track=?),0)+1)""",
        arrayOf(day, uid, day, uid),
    )
    execSQL("DELETE FROM daily WHERE day<?", arrayOf(day - 365))
}

fun MusicDb.statistics(period: Period, today: LocalDate = LocalDate.now()): Statistics =
    readableDatabase.atomic {
        val start = period.start(today)
        val from =
            if (start == null) "SELECT uid,plays FROM history"
            else
                "SELECT track AS uid,sum(plays) AS plays FROM daily WHERE day BETWEEN ? AND ? GROUP BY track"
        val args = start?.let { arrayOf(it.toEpochDay().toString(), today.toEpochDay().toString()) }
        val source = " FROM ($from) h JOIN song s ON s.uid=h.uid"
        val top =
            rawQuery(
                    "SELECT s.id,h.plays$source ORDER BY h.plays DESC,s.title COLLATE NOCASE,s.uid LIMIT 10",
                    args,
                )
                .use {
                    buildList {
                        while (it.moveToNext()) add(TopTrack(it.getString(0), it.getLong(1)))
                    }
                }
        rawQuery(
                "SELECT coalesce(sum(h.plays),0),count(*),count(distinct s.artist),count(distinct s.album)$source",
                args,
            )
            .use {
                check(it.moveToFirst())
                Statistics(it.getLong(0), it.getInt(1), it.getInt(2), it.getInt(3), top)
            }
    }
