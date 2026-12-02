package com.mindora.server

import com.mindora.server.auth.AUTH_JWT
import com.mindora.server.auth.configureAuth
import com.mindora.server.config.AppConfig
import com.mindora.server.db.Database
import com.mindora.server.routes.dashboardRoutes
import com.mindora.server.routes.healthRoutes
import com.mindora.server.routes.meRoutes
import com.mindora.server.routes.profileRoutes
import com.mindora.server.routes.sessionRoutes
import com.mindora.server.routes.statsRoutes
import com.mindora.server.routes.taskRoutes
import io.ktor.http.HttpHeaders
import io.ktor.http.HttpMethod
import io.ktor.http.HttpStatusCode
import io.ktor.serialization.kotlinx.json.json
import io.ktor.server.application.Application
import io.ktor.server.application.install
import io.ktor.server.auth.authenticate
import io.ktor.server.engine.embeddedServer
import io.ktor.server.netty.Netty
import io.ktor.server.plugins.BadRequestException
import io.ktor.server.plugins.calllogging.CallLogging
import io.ktor.server.plugins.contentnegotiation.ContentNegotiation
import io.ktor.server.plugins.cors.routing.CORS
import io.ktor.server.plugins.statuspages.StatusPages
import io.ktor.server.response.respond
import io.ktor.server.routing.routing
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

fun main() {
    val config = AppConfig.load()
    val db = Database.connect(config)
    embeddedServer(Netty, port = config.port, host = "0.0.0.0") {
        mindoraModule(config.jwtSecret, db)
    }.start(wait = true)
}

/** Everything the server does. Tests call this directly with their own settings. */
fun Application.mindoraModule(jwtSecret: String, db: Database) {
    install(ContentNegotiation) {
        json(Json {
            encodeDefaults = true
            explicitNulls = false
            ignoreUnknownKeys = true
        })
    }
    install(CORS) {
        anyHost()
        allowHeader(HttpHeaders.Authorization)
        allowHeader(HttpHeaders.ContentType)
        allowMethod(HttpMethod.Put)
        allowMethod(HttpMethod.Patch)
        allowMethod(HttpMethod.Delete)
    }
    install(CallLogging)
    install(StatusPages) {
        exception<ApiException> { call, e ->
            call.respond(e.status, ApiResponse(success = false, message = e.message))
        }
        exception<BadRequestException> { call, _ ->
            call.respond(HttpStatusCode.BadRequest, ApiResponse(success = false, message = "Invalid request body."))
        }
        exception<Throwable> { call, e ->
            call.application.environment.log.error("Unhandled error", e)
            call.respond(
                HttpStatusCode.InternalServerError,
                ApiResponse(success = false, message = "Something went wrong. Please try again."),
            )
        }
    }
    configureAuth(jwtSecret)

    routing {
        healthRoutes(db)
        authenticate(AUTH_JWT) {
            meRoutes()
            taskRoutes(db)
            sessionRoutes(db)
            statsRoutes(db)
            dashboardRoutes(db)
            profileRoutes(db)
        }
    }
}

/** Same shape as the Node.js backend's replies: { success, message }. */
@Serializable
data class ApiResponse(val success: Boolean, val message: String? = null)

/** Throw this from a route to send { success: false, message } with [status]. */
class ApiException(val status: HttpStatusCode, override val message: String) : Exception(message)
