package com.mindora.server

import io.ktor.http.HttpStatusCode
import kotlinx.serialization.json.int
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlin.test.Test
import kotlin.test.assertEquals

class SessionRoutesTest {

    @Test
    fun `saves a session linked to a task and counts it on the task`() = dbTest { db ->
        val user = freshUser(db)
        val taskId = call("POST", "/api/tasks", user, """{"title":"Problem Set 4","plannedSessions":2}""")
            .json()["task"]!!.jsonObject["id"]!!.jsonPrimitive.int

        val res = call("POST", "/api/sessions", user, """{"taskId":$taskId,"mode":"pomodoro","durationSeconds":1500}""")
        assertEquals(HttpStatusCode.Created, res.status)
        val session = res.json()["session"]!!.jsonObject
        assertEquals("Problem Set 4", session["taskTitle"]!!.jsonPrimitive.content)
        assertEquals(1500, session["durationSeconds"]!!.jsonPrimitive.int)

        val task = call("GET", "/api/tasks", user).json()["tasks"]!!.jsonArray.single().jsonObject
        assertEquals(1, task["completedSessions"]!!.jsonPrimitive.int)

        val list = call("GET", "/api/sessions?limit=5", user).json()["sessions"]!!.jsonArray
        assertEquals(1, list.size)
    }

    @Test
    fun `session without a task is allowed`() = dbTest { db ->
        val user = freshUser(db)
        val res = call("POST", "/api/sessions", user, """{"mode":"stopwatch","durationSeconds":600}""")
        assertEquals(HttpStatusCode.Created, res.status)
    }

    @Test
    fun `rejects bad sessions`() = dbTest { db ->
        val user = freshUser(db)
        assertEquals(HttpStatusCode.BadRequest, call("POST", "/api/sessions", user, """{"durationSeconds":0}""").status)
        assertEquals(HttpStatusCode.BadRequest, call("POST", "/api/sessions", user, """{"mode":"nap","durationSeconds":60}""").status)
        assertEquals(HttpStatusCode.NotFound, call("POST", "/api/sessions", user, """{"taskId":999,"durationSeconds":60}""").status)
        assertEquals(
            HttpStatusCode.BadRequest,
            call("POST", "/api/sessions", user, """{"durationSeconds":60,"startedAt":"2999-01-01T00:00:00Z"}""").status,
        )
    }
}
