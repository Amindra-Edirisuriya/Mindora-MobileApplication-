package com.mindora.server.routes

import com.mindora.server.ApiException
import com.mindora.server.auth.userId
import com.mindora.server.db.Database
import com.mindora.server.db.getInstant
import com.mindora.server.db.getIntOrNull
import io.ktor.http.HttpStatusCode
import io.ktor.server.request.receive
import io.ktor.server.response.respond
import io.ktor.server.routing.Route
import io.ktor.server.routing.get
import io.ktor.server.routing.post
import kotlinx.serialization.Serializable
import java.sql.ResultSet
import java.time.Instant

@Serializable
data class SessionDto(
    val id: Int,
    val taskId: Int?,
    val taskTitle: String?,
    val mode: String,
    val durationSeconds: Int,
    val startedAt: String,
    val endedAt: String,
)

@Serializable
data class SessionResponse(val success: Boolean = true, val session: SessionDto)

@Serializable
data class SessionListResponse(val success: Boolean = true, val sessions: List<SessionDto>)

@Serializable
data class CreateSessionRequest(
    val taskId: Int? = null,
    val mode: String = "pomodoro",
    val durationSeconds: Int,
    /** When the session began; defaults to now minus the duration. */
    val startedAt: String? = null,
)

private const val MAX_SESSION_SECONDS = 24 * 60 * 60

const val SESSION_COLUMNS = """
    s.id, s.task_id, t.title AS task_title, s.mode, s.duration_seconds, s.started_at, s.ended_at
"""

fun ResultSet.toSession() = SessionDto(
    id = getInt("id"),
    taskId = getIntOrNull("task_id"),
    taskTitle = getString("task_title"),
    mode = getString("mode"),
    durationSeconds = getInt("duration_seconds"),
    startedAt = getInstant("started_at")!!.toString(),
    endedAt = getInstant("ended_at")!!.toString(),
)

/**
 * POST /api/sessions          save a finished focus session
 * GET  /api/sessions?limit=20 most recent sessions first
 */
fun Route.sessionRoutes(db: Database) {
    post("/api/sessions") {
        val userId = call.userId
        val body = call.receive<CreateSessionRequest>()

        if (body.mode !in setOf("pomodoro", "stopwatch")) {
            throw ApiException(HttpStatusCode.BadRequest, "Mode must be pomodoro or stopwatch.")
        }
        if (body.durationSeconds !in 1..MAX_SESSION_SECONDS) {
            throw ApiException(HttpStatusCode.BadRequest, "Duration must be between 1 second and 24 hours.")
        }
        body.taskId?.let { loadTask(db, userId, it) } // 404 unless it's this user's task

        val now = Instant.now()
        val startedAt = parseInstantOrNull(body.startedAt, "startedAt")
            ?: now.minusSeconds(body.durationSeconds.toLong())
        if (startedAt.isAfter(now)) {
            throw ApiException(HttpStatusCode.BadRequest, "startedAt cannot be in the future.")
        }

        val id = db.queryOne(
            """INSERT INTO focus_sessions (user_id, task_id, mode, duration_seconds, started_at, ended_at)
               VALUES (?, ?, ?, ?, ?, ?) RETURNING id""",
            userId, body.taskId, body.mode, body.durationSeconds, startedAt, now,
        ) { it.getInt("id") }!!

        val session = db.queryOne(
            "SELECT $SESSION_COLUMNS FROM focus_sessions s LEFT JOIN tasks t ON t.id = s.task_id WHERE s.id = ?",
            id,
        ) { it.toSession() }!!
        call.respond(HttpStatusCode.Created, SessionResponse(session = session))
    }

    get("/api/sessions") {
        val limit = (call.request.queryParameters["limit"]?.toIntOrNull() ?: 20).coerceIn(1, 100)
        val sessions = db.query(
            """SELECT $SESSION_COLUMNS FROM focus_sessions s LEFT JOIN tasks t ON t.id = s.task_id
               WHERE s.user_id = ? ORDER BY s.started_at DESC, s.id DESC LIMIT ?""",
            call.userId, limit,
        ) { it.toSession() }
        call.respond(SessionListResponse(sessions = sessions))
    }
}
