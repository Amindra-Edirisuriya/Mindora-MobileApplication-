package com.mindora.server.routes

import com.mindora.server.ApiException
import io.ktor.http.HttpStatusCode
import io.ktor.server.application.ApplicationCall
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneOffset

/**
 * The phone's UTC offset in minutes, sent as `?utcOffset=330` (Sri Lanka = +5:30).
 * Used so "today" and "this week" match the user's clock, not the server's.
 */
fun ApplicationCall.userOffset(): ZoneOffset {
    val raw = request.queryParameters["utcOffset"] ?: return ZoneOffset.UTC
    val minutes = raw.toIntOrNull()
        ?.takeIf { it in -12 * 60..14 * 60 }
        ?: throw ApiException(HttpStatusCode.BadRequest, "utcOffset must be minutes between -720 and 840.")
    return ZoneOffset.ofTotalSeconds(minutes * 60)
}

fun ZoneOffset.today(now: Instant = Instant.now()): LocalDate = now.atOffset(this).toLocalDate()

fun LocalDate.startInstant(offset: ZoneOffset): Instant = atStartOfDay().toInstant(offset)

/** Parses an ISO-8601 timestamp such as 2026-12-02T17:00:00Z, or null. */
fun parseInstantOrNull(value: String?, field: String): Instant? {
    if (value.isNullOrBlank()) return null
    return try {
        Instant.parse(value)
    } catch (_: Exception) {
        throw ApiException(HttpStatusCode.BadRequest, "$field must be an ISO-8601 date-time.")
    }
}

fun ApplicationCall.idParam(): Int =
    parameters["id"]?.toIntOrNull()
        ?: throw ApiException(HttpStatusCode.BadRequest, "Invalid id.")
