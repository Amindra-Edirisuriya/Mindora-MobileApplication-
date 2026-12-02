package com.mindora.server.routes

import com.mindora.server.ApiException
import com.mindora.server.ApiResponse
import com.mindora.server.auth.userId
import com.mindora.server.db.Database
import com.mindora.server.db.getInstant
import io.ktor.http.HttpStatusCode
import io.ktor.server.request.receive
import io.ktor.server.response.respond
import io.ktor.server.routing.Route
import io.ktor.server.routing.delete
import io.ktor.server.routing.get
import io.ktor.server.routing.patch
import io.ktor.server.routing.post
import kotlinx.serialization.Serializable
import java.sql.ResultSet
import java.time.Instant

@Serializable
data class TaskDto(
    val id: Int,
    val title: String,
    val priority: String,
    val dueAt: String?,
    val plannedSessions: Int,
    val completedSessions: Int,
    val isDone: Boolean,
    val completedAt: String?,
    val createdAt: String,
)

@Serializable
data class TaskListResponse(
    val success: Boolean = true,
    val tasks: List<TaskDto>,
    val openCount: Int,
    val doneCount: Int,
)

@Serializable
data class TaskResponse(val success: Boolean = true, val task: TaskDto)

@Serializable
data class CreateTaskRequest(
    val title: String,
    val priority: String = "medium",
    val dueAt: String? = null,
    val plannedSessions: Int = 1,
)

/** Only the fields that are sent are changed. Send clearDueAt=true to remove the due date. */
@Serializable
data class UpdateTaskRequest(
    val title: String? = null,
    val priority: String? = null,
    val dueAt: String? = null,
    val clearDueAt: Boolean = false,
    val plannedSessions: Int? = null,
    val isDone: Boolean? = null,
)

private val PRIORITIES = setOf("high", "medium", "low")

/** Columns for TaskDto; completed_sessions counts focus sessions linked to the task. */
const val TASK_COLUMNS = """
    t.id, t.title, t.priority, t.due_at, t.planned_sessions, t.is_done, t.completed_at, t.created_at,
    (SELECT COUNT(*) FROM focus_sessions s WHERE s.task_id = t.id)::int AS completed_sessions
"""

fun ResultSet.toTask() = TaskDto(
    id = getInt("id"),
    title = getString("title"),
    priority = getString("priority"),
    dueAt = getInstant("due_at")?.toString(),
    plannedSessions = getInt("planned_sessions"),
    completedSessions = getInt("completed_sessions"),
    isDone = getBoolean("is_done"),
    completedAt = getInstant("completed_at")?.toString(),
    createdAt = getInstant("created_at")!!.toString(),
)

private fun validTitle(title: String): String {
    val t = title.trim()
    if (t.isEmpty()) throw ApiException(HttpStatusCode.BadRequest, "Task title is required.")
    if (t.length > 200) throw ApiException(HttpStatusCode.BadRequest, "Task title must be 200 characters or fewer.")
    return t
}

private fun validPriority(priority: String): String {
    val p = priority.lowercase()
    if (p !in PRIORITIES) throw ApiException(HttpStatusCode.BadRequest, "Priority must be high, medium or low.")
    return p
}

private fun validSessions(n: Int): Int {
    if (n !in 1..20) throw ApiException(HttpStatusCode.BadRequest, "Planned sessions must be between 1 and 20.")
    return n
}

/**
 * GET    /api/tasks?filter=all|today|upcoming|done&utcOffset=330
 * POST   /api/tasks
 * PATCH  /api/tasks/{id}
 * DELETE /api/tasks/{id}
 */
fun Route.taskRoutes(db: Database) {
    get("/api/tasks") {
        val userId = call.userId
        val offset = call.userOffset()
        val tomorrow = offset.today().plusDays(1).startInstant(offset)

        // Open tasks: soonest due first (no due date last), then high priority first.
        val openOrder = """
            ORDER BY t.due_at ASC NULLS LAST,
                     CASE t.priority WHEN 'high' THEN 0 WHEN 'medium' THEN 1 ELSE 2 END, t.id
        """
        val (where, order, params) = when (call.request.queryParameters["filter"] ?: "all") {
            "all" -> Triple(
                "t.user_id = ?",
                "ORDER BY t.is_done, t.due_at ASC NULLS LAST, t.completed_at DESC, t.id",
                listOf<Any?>(userId),
            )
            // Due today, plus anything overdue.
            "today" -> Triple("t.user_id = ? AND NOT t.is_done AND t.due_at < ?", openOrder, listOf(userId, tomorrow))
            "upcoming" -> Triple(
                "t.user_id = ? AND NOT t.is_done AND (t.due_at >= ? OR t.due_at IS NULL)",
                openOrder,
                listOf(userId, tomorrow),
            )
            "done" -> Triple("t.user_id = ? AND t.is_done", "ORDER BY t.completed_at DESC, t.id", listOf(userId))
            else -> throw ApiException(HttpStatusCode.BadRequest, "filter must be all, today, upcoming or done.")
        }

        val tasks = db.query("SELECT $TASK_COLUMNS FROM tasks t WHERE $where $order", *params.toTypedArray()) {
            it.toTask()
        }
        val counts = db.queryOne(
            "SELECT COUNT(*) FILTER (WHERE NOT is_done)::int AS open, COUNT(*) FILTER (WHERE is_done)::int AS done " +
                "FROM tasks WHERE user_id = ?",
            userId,
        ) { it.getInt("open") to it.getInt("done") }!!

        call.respond(TaskListResponse(tasks = tasks, openCount = counts.first, doneCount = counts.second))
    }

    post("/api/tasks") {
        val body = call.receive<CreateTaskRequest>()
        val id = db.queryOne(
            "INSERT INTO tasks (user_id, title, priority, due_at, planned_sessions) VALUES (?, ?, ?, ?, ?) RETURNING id",
            call.userId,
            validTitle(body.title),
            validPriority(body.priority),
            parseInstantOrNull(body.dueAt, "dueAt"),
            validSessions(body.plannedSessions),
        ) { it.getInt("id") }!!
        call.respond(HttpStatusCode.Created, TaskResponse(task = loadTask(db, call.userId, id)))
    }

    patch("/api/tasks/{id}") {
        val id = call.idParam()
        val userId = call.userId
        val body = call.receive<UpdateTaskRequest>()
        loadTask(db, userId, id) // 404 if it isn't this user's task

        val sets = mutableListOf<String>()
        val params = mutableListOf<Any?>()
        body.title?.let { sets += "title = ?"; params += validTitle(it) }
        body.priority?.let { sets += "priority = ?"; params += validPriority(it) }
        body.plannedSessions?.let { sets += "planned_sessions = ?"; params += validSessions(it) }
        if (body.clearDueAt) {
            sets += "due_at = NULL"
        } else if (body.dueAt != null) {
            sets += "due_at = ?"; params += parseInstantOrNull(body.dueAt, "dueAt")
        }
        body.isDone?.let { done ->
            sets += "is_done = ?"; params += done
            sets += "completed_at = ?"; params += if (done) Instant.now() else null
        }

        if (sets.isNotEmpty()) {
            db.update("UPDATE tasks SET ${sets.joinToString()} WHERE id = ? AND user_id = ?", *params.toTypedArray(), id, userId)
        }
        call.respond(TaskResponse(task = loadTask(db, userId, id)))
    }

    delete("/api/tasks/{id}") {
        val deleted = db.update("DELETE FROM tasks WHERE id = ? AND user_id = ?", call.idParam(), call.userId)
        if (deleted == 0) throw ApiException(HttpStatusCode.NotFound, "Task not found.")
        call.respond(ApiResponse(success = true, message = "Task deleted."))
    }
}

suspend fun loadTask(db: Database, userId: Int, id: Int): TaskDto =
    db.queryOne("SELECT $TASK_COLUMNS FROM tasks t WHERE t.id = ? AND t.user_id = ?", id, userId) { it.toTask() }
        ?: throw ApiException(HttpStatusCode.NotFound, "Task not found.")
