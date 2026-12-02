package com.mindora.server.auth

import com.auth0.jwt.JWT
import com.auth0.jwt.algorithms.Algorithm
import com.mindora.server.ApiResponse
import io.ktor.http.HttpStatusCode
import io.ktor.server.application.Application
import io.ktor.server.application.ApplicationCall
import io.ktor.server.application.install
import io.ktor.server.auth.Authentication
import io.ktor.server.auth.jwt.JWTPrincipal
import io.ktor.server.auth.jwt.jwt
import io.ktor.server.auth.principal
import io.ktor.server.response.respond

const val AUTH_JWT = "mindora-jwt"

/**
 * Accepts the tokens the Node.js backend creates on login:
 *   jwt.sign({ userId: user.id }, JWT_SECRET, { expiresIn: '1h' })   (HS256)
 */
fun Application.configureAuth(jwtSecret: String) {
    install(Authentication) {
        jwt(AUTH_JWT) {
            verifier(JWT.require(Algorithm.HMAC256(jwtSecret)).build())
            validate { credential ->
                val userId = credential.payload.getClaim("userId").asInt()
                if (userId != null) JWTPrincipal(credential.payload) else null
            }
            challenge { _, _ ->
                call.respond(
                    HttpStatusCode.Unauthorized,
                    ApiResponse(success = false, message = "Invalid or expired token."),
                )
            }
        }
    }
}

/** The logged-in user's id, taken from the verified token. */
val ApplicationCall.userId: Int
    get() = principal<JWTPrincipal>()!!.payload.getClaim("userId").asInt()
