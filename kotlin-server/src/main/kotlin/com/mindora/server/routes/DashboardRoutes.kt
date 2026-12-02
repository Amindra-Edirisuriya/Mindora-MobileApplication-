package com.mindora.server.routes

import com.mindora.server.ApiException
import com.mindora.server.auth.userId
import com.mindora.server.db.Database
import io.ktor.http.HttpStatusCode
import io.ktor.server.response.respond
import io.ktor.server.routing.Route
import io.ktor.server.routing.get
import kotlinx.serialization.Serializable

@Serializable
data class DashboardResponse(
    val success: Boolean = true,
    val fullName: String,
    val focusedTodaySeconds: Int,
    /** Open tasks due today or overdue. */
    val tasksDueToday: Int,
    /** Tasks finished today. */
    val tasksDoneToday: Int,
    /** The first open task to work on (soonest due, then highest priority). */
    val upNext: TaskDto?,
    /** Open tasks due today/overdue, then tasks finished today (max 5). */
    val todayTasks: List<TaskDto>,
)

/** GET /api/dashboard?utcOffset=330 — everything the Home screen shows, in one call. */
fun Route.dashboardRoutes(db: Database) {
    get("/api/dashboard") {
        val userId = call.userId
        val offset = call.userOffset()
        val today = offset.today()
        val start = today.startInstant(offset)
        val tomorrow = today.plusDays(1).startInstant(offset)

        val fullName = db.queryOne("SELECT full_name FROM users WHERE id = ?", userId) { it.getString("full_name") }
            ?: throw ApiException(HttpStatusCode.NotFound, "Account not found.")

        val focused = focusSecondsByDay(db, userId, start, tomorrow, offset)[today] ?: 0

        val priorityOrder = "CASE t.priority WHEN 'high' THEN 0 WHEN 'medium' THEN 1 ELSE 2 END"

        val dueToday = db.query(
            "SELECT $TASK_COLUMNS FROM tasks t WHERE t.user_id = ? AND NOT t.is_done AND t.due_at < ? " +
                "ORDER BY t.due_at, $priorityOrder, t.id",
            userId, tomorrow,
        ) { it.toTask() }

        val doneToday = db.query(
            "SELECT $TASK_COLUMNS FROM tasks t WHERE t.user_id = ? AND t.is_done AND t.completed_at >= ? AND t.completed_at < ? " +
                "ORDER BY t.completed_at DESC",
            userId, start, tomorrow,
        ) { it.toTask() }

        val upNext = dueToday.firstOrNull() ?: db.queryOne(
            "SELECT $TASK_COLUMNS FROM tasks t WHERE t.user_id = ? AND NOT t.is_done " +
                "ORDER BY t.due_at ASC NULLS LAST, $priorityOrder, t.id LIMIT 1",
            userId,
        ) { it.toTask() }

        call.respond(
            DashboardResponse(
                fullName = fullName,
                focusedTodaySeconds = focused,
                tasksDueToday = dueToday.size,
                tasksDoneToday = doneToday.size,
                upNext = upNext,
                todayTasks = (dueToday + doneToday).take(5),
            ),
        )
    }
}
