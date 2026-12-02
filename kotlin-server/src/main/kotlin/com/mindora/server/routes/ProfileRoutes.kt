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
import io.ktor.server.routing.get
import io.ktor.server.routing.patch
import io.ktor.server.routing.put
import kotlinx.serialization.Serializable

@Serializable
data class SettingsDto(
    val focusMinutes: Int = 25,
    val breakMinutes: Int = 5,
    val reminders: Boolean = true,
    val darkMode: Boolean = false,
)

@Serializable
data class ProfileResponse(
    val success: Boolean = true,
    val fullName: String,
    val email: String,
    val memberSince: String,
    val settings: SettingsDto,
)

@Serializable
data class SettingsResponse(val success: Boolean = true, val settings: SettingsDto)

/** Only the fields that are sent are changed. */
@Serializable
data class UpdateSettingsRequest(
    val focusMinutes: Int? = null,
    val breakMinutes: Int? = null,
    val reminders: Boolean? = null,
    val darkMode: Boolean? = null,
)

@Serializable
data class UpdateProfileRequest(val fullName: String)

suspend fun loadSettings(db: Database, userId: Int): SettingsDto =
    db.queryOne(
        "SELECT focus_minutes, break_minutes, reminders, dark_mode FROM user_settings WHERE user_id = ?",
        userId,
    ) {
        SettingsDto(
            focusMinutes = it.getInt("focus_minutes"),
            breakMinutes = it.getInt("break_minutes"),
            reminders = it.getBoolean("reminders"),
            darkMode = it.getBoolean("dark_mode"),
        )
    } ?: SettingsDto()

/**
 * GET   /api/profile   name, email and settings
 * PATCH /api/profile   change display name
 * PUT   /api/settings  change focus/break length, reminders, dark mode
 *
 * Email and password stay with the Node.js auth backend.
 */
fun Route.profileRoutes(db: Database) {
    get("/api/profile") {
        val userId = call.userId
        val user = db.queryOne("SELECT full_name, email, created_at FROM users WHERE id = ?", userId) {
            Triple(it.getString("full_name"), it.getString("email"), it.getInstant("created_at")!!)
        } ?: throw ApiException(HttpStatusCode.NotFound, "Account not found.")

        call.respond(
            ProfileResponse(
                fullName = user.first,
                email = user.second,
                memberSince = user.third.toString(),
                settings = loadSettings(db, userId),
            ),
        )
    }

    patch("/api/profile") {
        val name = call.receive<UpdateProfileRequest>().fullName.trim()
        if (name.isEmpty()) throw ApiException(HttpStatusCode.BadRequest, "Full name is required.")
        if (name.length > 120) throw ApiException(HttpStatusCode.BadRequest, "Full name must be 120 characters or fewer.")
        db.update("UPDATE users SET full_name = ? WHERE id = ?", name, call.userId)
        call.respond(ApiResponse(success = true, message = "Profile updated."))
    }

    put("/api/settings") {
        val userId = call.userId
        val body = call.receive<UpdateSettingsRequest>()
        val current = loadSettings(db, userId)
        val next = SettingsDto(
            focusMinutes = body.focusMinutes ?: current.focusMinutes,
            breakMinutes = body.breakMinutes ?: current.breakMinutes,
            reminders = body.reminders ?: current.reminders,
            darkMode = body.darkMode ?: current.darkMode,
        )
        if (next.focusMinutes !in 5..120) {
            throw ApiException(HttpStatusCode.BadRequest, "Focus length must be between 5 and 120 minutes.")
        }
        if (next.breakMinutes !in 1..60) {
            throw ApiException(HttpStatusCode.BadRequest, "Break length must be between 1 and 60 minutes.")
        }

        db.update(
            """INSERT INTO user_settings (user_id, focus_minutes, break_minutes, reminders, dark_mode, updated_at)
               VALUES (?, ?, ?, ?, ?, NOW())
               ON CONFLICT (user_id) DO UPDATE SET
                   focus_minutes = EXCLUDED.focus_minutes,
                   break_minutes = EXCLUDED.break_minutes,
                   reminders = EXCLUDED.reminders,
                   dark_mode = EXCLUDED.dark_mode,
                   updated_at = NOW()""",
            userId, next.focusMinutes, next.breakMinutes, next.reminders, next.darkMode,
        )
        call.respond(SettingsResponse(settings = next))
    }
}
