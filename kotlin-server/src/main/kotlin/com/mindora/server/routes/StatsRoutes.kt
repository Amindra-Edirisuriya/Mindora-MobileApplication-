package com.mindora.server.routes

import com.mindora.server.ApiException
import com.mindora.server.auth.userId
import com.mindora.server.db.Database
import com.mindora.server.db.getInstant
import io.ktor.http.HttpStatusCode
import io.ktor.server.response.respond
import io.ktor.server.routing.Route
import io.ktor.server.routing.get
import kotlinx.serialization.Serializable
import java.time.DayOfWeek
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneOffset
import java.time.temporal.TemporalAdjusters

@Serializable
data class WeeklyStatsResponse(
    val success: Boolean = true,
    /** Monday of the week, e.g. 2026-11-30 */
    val weekStart: String,
    /** Focus seconds per day, Monday first (7 values). */
    val dailySeconds: List<Int>,
    val totalSeconds: Int,
    val previousWeekSeconds: Int,
    /** Change vs previous week in percent; null when last week had no focus time. */
    val changePercent: Int?,
    val tasksDone: Int,
    val sessions: Int,
    /** 0 = Monday … 6 = Sunday when this is the current week, otherwise null. */
    val todayIndex: Int?,
)

/** Focus seconds per local day between [from] (inclusive) and [to] (exclusive). */
suspend fun focusSecondsByDay(
    db: Database,
    userId: Int,
    from: Instant,
    to: Instant,
    offset: ZoneOffset,
): Map<LocalDate, Int> {
    val rows = db.query(
        "SELECT started_at, duration_seconds FROM focus_sessions WHERE user_id = ? AND started_at >= ? AND started_at < ?",
        userId, from, to,
    ) { it.getInstant("started_at")!! to it.getInt("duration_seconds") }
    return rows.groupBy({ it.first.atOffset(offset).toLocalDate() }, { it.second }).mapValues { it.value.sum() }
}

/**
 * GET /api/stats/weekly?utcOffset=330&weeksAgo=0
 * Totals for one Monday–Sunday week in the user's time zone.
 */
fun Route.statsRoutes(db: Database) {
    get("/api/stats/weekly") {
        val userId = call.userId
        val offset = call.userOffset()
        val weeksAgo = call.request.queryParameters["weeksAgo"]?.toIntOrNull() ?: 0
        if (weeksAgo !in 0..520) throw ApiException(HttpStatusCode.BadRequest, "weeksAgo must be between 0 and 520.")

        val today = offset.today()
        val monday = today.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY)).minusWeeks(weeksAgo.toLong())
        val from = monday.startInstant(offset)
        val to = monday.plusWeeks(1).startInstant(offset)
        val prevFrom = monday.minusWeeks(1).startInstant(offset)

        val byDay = focusSecondsByDay(db, userId, from, to, offset)
        val daily = (0L until 7L).map { byDay[monday.plusDays(it)] ?: 0 }
        val total = daily.sum()

        val previous = db.queryOne(
            "SELECT COALESCE(SUM(duration_seconds), 0)::int AS s FROM focus_sessions WHERE user_id = ? AND started_at >= ? AND started_at < ?",
            userId, prevFrom, from,
        ) { it.getInt("s") }!!

        val sessions = db.queryOne(
            "SELECT COUNT(*)::int AS n FROM focus_sessions WHERE user_id = ? AND started_at >= ? AND started_at < ?",
            userId, from, to,
        ) { it.getInt("n") }!!

        val tasksDone = db.queryOne(
            "SELECT COUNT(*)::int AS n FROM tasks WHERE user_id = ? AND is_done AND completed_at >= ? AND completed_at < ?",
            userId, from, to,
        ) { it.getInt("n") }!!

        call.respond(
            WeeklyStatsResponse(
                weekStart = monday.toString(),
                dailySeconds = daily,
                totalSeconds = total,
                previousWeekSeconds = previous,
                changePercent = if (previous > 0) Math.round((total - previous) * 100.0 / previous).toInt() else null,
                tasksDone = tasksDone,
                sessions = sessions,
                todayIndex = if (weeksAgo == 0) today.dayOfWeek.value - 1 else null,
            ),
        )
    }
}
