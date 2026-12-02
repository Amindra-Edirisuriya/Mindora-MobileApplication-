package com.mindora.server

import kotlinx.serialization.json.int
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonPrimitive
import java.time.DayOfWeek
import java.time.LocalDate
import java.time.ZoneOffset
import java.time.temporal.TemporalAdjusters
import kotlin.test.Test
import kotlin.test.assertEquals

class StatsRoutesTest {

    private val offset = ZoneOffset.ofHoursMinutes(5, 30)

    /** 10:00 local time on the given day of the current week. */
    private fun thisWeek(day: DayOfWeek, weeksBack: Long = 0) =
        LocalDate.now(offset).with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY))
            .minusWeeks(weeksBack).with(TemporalAdjusters.nextOrSame(day))
            .atTime(10, 0).toInstant(offset)

    @Test
    fun `weekly totals, per-day minutes and change vs last week`() = dbTest { db ->
        val user = freshUser(db)
        suspend fun session(at: java.time.Instant, minutes: Int) = db.update(
            "INSERT INTO focus_sessions (user_id, mode, duration_seconds, started_at) VALUES (?, 'pomodoro', ?, ?)",
            user, minutes * 60, at,
        )
        session(thisWeek(DayOfWeek.MONDAY), 25)
        session(thisWeek(DayOfWeek.MONDAY), 25)
        session(thisWeek(DayOfWeek.MONDAY, weeksBack = 1), 40)
        db.update(
            "INSERT INTO tasks (user_id, title, is_done, completed_at) VALUES (?, 'Lab report', TRUE, ?)",
            user, thisWeek(DayOfWeek.MONDAY),
        )

        val stats = call("GET", "/api/stats/weekly?utcOffset=330", user).json()
        val daily = stats["dailySeconds"]!!.jsonArray.map { it.jsonPrimitive.int }
        assertEquals(listOf(3000, 0, 0, 0, 0, 0, 0), daily)
        assertEquals(3000, stats["totalSeconds"]!!.jsonPrimitive.int)
        assertEquals(2400, stats["previousWeekSeconds"]!!.jsonPrimitive.int)
        assertEquals(25, stats["changePercent"]!!.jsonPrimitive.int)
        assertEquals(2, stats["sessions"]!!.jsonPrimitive.int)
        assertEquals(1, stats["tasksDone"]!!.jsonPrimitive.int)

        val lastWeek = call("GET", "/api/stats/weekly?utcOffset=330&weeksAgo=1", user).json()
        assertEquals(2400, lastWeek["totalSeconds"]!!.jsonPrimitive.int)
        assertEquals("null", lastWeek["todayIndex"]?.toString() ?: "null")
    }
}
