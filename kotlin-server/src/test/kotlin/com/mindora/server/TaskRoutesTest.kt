package com.mindora.server

import io.ktor.client.request.delete
import io.ktor.client.request.get
import io.ktor.client.request.header
import io.ktor.client.request.patch
import io.ktor.client.request.post
import io.ktor.client.request.setBody
import io.ktor.client.statement.HttpResponse
import io.ktor.client.statement.bodyAsText
import io.ktor.http.ContentType
import io.ktor.http.HttpHeaders
import io.ktor.http.HttpStatusCode
import io.ktor.http.contentType
import io.ktor.server.testing.ApplicationTestBuilder
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.int
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import java.time.Instant
import java.time.temporal.ChronoUnit
import kotlin.test.Test
import kotlin.test.assertEquals

/** JSON helpers shared by the route tests. */
suspend fun HttpResponse.json(): JsonObject = Json.parseToJsonElement(bodyAsText()).jsonObject

suspend fun ApplicationTestBuilder.call(
    method: String,
    path: String,
    userId: Int,
    body: String? = null,
): HttpResponse {
    val auth = "Bearer ${nodeStyleToken(userId)}"
    return when (method) {
        "GET" -> client.get(path) { header(HttpHeaders.Authorization, auth) }
        "DELETE" -> client.delete(path) { header(HttpHeaders.Authorization, auth) }
        "POST" -> client.post(path) {
            header(HttpHeaders.Authorization, auth); contentType(ContentType.Application.Json); setBody(body)
        }
        "PATCH" -> client.patch(path) {
            header(HttpHeaders.Authorization, auth); contentType(ContentType.Application.Json); setBody(body)
        }
        else -> error("unsupported $method")
    }
}

class TaskRoutesTest {

    @Test
    fun `create, list, complete and delete a task`() = dbTest { db ->
        val user = freshUser(db)
        val due = Instant.now().plus(2, ChronoUnit.HOURS)

        val created = call("POST", "/api/tasks", user, """{"title":"  Problem Set 4 ","priority":"high","dueAt":"$due","plannedSessions":2}""")
        assertEquals(HttpStatusCode.Created, created.status)
        val task = created.json()["task"]!!.jsonObject
        assertEquals("Problem Set 4", task["title"]!!.jsonPrimitive.content)
        val id = task["id"]!!.jsonPrimitive.int

        val list = call("GET", "/api/tasks?filter=all", user).json()
        assertEquals(1, list["openCount"]!!.jsonPrimitive.int)
        assertEquals(1, list["tasks"]!!.jsonArray.size)

        val done = call("PATCH", "/api/tasks/$id", user, """{"isDone":true}""").json()["task"]!!.jsonObject
        assertEquals("true", done["isDone"]!!.jsonPrimitive.content)

        val doneList = call("GET", "/api/tasks?filter=done", user).json()
        assertEquals(1, doneList["doneCount"]!!.jsonPrimitive.int)

        assertEquals(HttpStatusCode.OK, call("DELETE", "/api/tasks/$id", user).status)
        assertEquals(HttpStatusCode.NotFound, call("DELETE", "/api/tasks/$id", user).status)
    }

    @Test
    fun `today and upcoming filters split by the user's day`() = dbTest { db ->
        val user = freshUser(db)
        val now = Instant.now()
        call("POST", "/api/tasks", user, """{"title":"Overdue","dueAt":"${now.minus(2, ChronoUnit.DAYS)}"}""")
        call("POST", "/api/tasks", user, """{"title":"Next week","dueAt":"${now.plus(7, ChronoUnit.DAYS)}"}""")
        call("POST", "/api/tasks", user, """{"title":"Someday"}""")

        val today = call("GET", "/api/tasks?filter=today&utcOffset=330", user).json()["tasks"]!!.jsonArray
        assertEquals(listOf("Overdue"), today.map { it.jsonObject["title"]!!.jsonPrimitive.content })

        val upcoming = call("GET", "/api/tasks?filter=upcoming&utcOffset=330", user).json()["tasks"]!!.jsonArray
        assertEquals(listOf("Next week", "Someday"), upcoming.map { it.jsonObject["title"]!!.jsonPrimitive.content })
    }

    @Test
    fun `users cannot see or change each other's tasks`() = dbTest { db ->
        val owner = freshUser(db)
        val other = db.queryOne(
            "INSERT INTO users (full_name, email, password_hash) VALUES ('Other', 'other@uni.lk', 'x') RETURNING id",
        ) { it.getInt("id") }!!
        val id = call("POST", "/api/tasks", owner, """{"title":"Mine"}""").json()["task"]!!.jsonObject["id"]!!.jsonPrimitive.int

        assertEquals(0, call("GET", "/api/tasks", other).json()["tasks"]!!.jsonArray.size)
        assertEquals(HttpStatusCode.NotFound, call("PATCH", "/api/tasks/$id", other, """{"isDone":true}""").status)
        assertEquals(HttpStatusCode.NotFound, call("DELETE", "/api/tasks/$id", other).status)
    }

    @Test
    fun `rejects invalid input with a message`() = dbTest { db ->
        val user = freshUser(db)
        val blank = call("POST", "/api/tasks", user, """{"title":"   "}""")
        assertEquals(HttpStatusCode.BadRequest, blank.status)
        assertEquals("Task title is required.", blank.json()["message"]!!.jsonPrimitive.content)

        assertEquals(HttpStatusCode.BadRequest, call("POST", "/api/tasks", user, """{"title":"x","priority":"urgent"}""").status)
        assertEquals(HttpStatusCode.BadRequest, call("GET", "/api/tasks?filter=nope", user).status)
        assertEquals(HttpStatusCode.BadRequest, call("POST", "/api/tasks", user, """not json""").status)
    }
}
