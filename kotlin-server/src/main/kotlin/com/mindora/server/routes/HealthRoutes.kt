package com.mindora.server.routes

import com.mindora.server.ApiResponse
import com.mindora.server.auth.userId
import com.mindora.server.db.Database
import io.ktor.http.HttpStatusCode
import io.ktor.server.response.respond
import io.ktor.server.routing.Route
import io.ktor.server.routing.get
import kotlinx.serialization.Serializable

fun Route.healthRoutes(db: Database) {
    get("/") {
        call.respond(ApiResponse(success = true, message = "Mindora Kotlin server is running."))
    }

    get("/api/health/db") {
        try {
            db.query("SELECT 1") { it.getInt(1) }
            call.respond(ApiResponse(success = true, message = "PostgreSQL connection successful."))
        } catch (e: Exception) {
            call.application.environment.log.error("Database health check failed: ${e.message}")
            call.respond(
                HttpStatusCode.InternalServerError,
                ApiResponse(success = false, message = "Database connection failed."),
            )
        }
    }
}

@Serializable
data class MeResponse(val success: Boolean = true, val userId: Int)

/** Lets the app check that its Node.js login token also works here. */
fun Route.meRoutes() {
    get("/api/me") {
        call.respond(MeResponse(userId = call.userId))
    }
}
