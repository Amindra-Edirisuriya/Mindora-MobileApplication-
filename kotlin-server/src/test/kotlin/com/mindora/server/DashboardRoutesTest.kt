package com.mindora.server

import io.ktor.http.HttpStatusCode
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.int
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import java.time.Instant
import java.time.temporal.ChronoUnit
import kotlin.test.Test
import kotlin.test.assertEquals

class DashboardRoutesTest {

    @Test
    fun `summarises today for the home screen`() = dbTest { db ->
        val user = freshUser(db, name = "Nimal Perera")
        val now = Instant.now()
        call("POST", "/api/tasks", user, """{"title":"Overdue essay","priority":"low","dueAt":"${now.minus(1, ChronoUnit.DAYS)}"}""")
        call("POST", "/api/tasks", user, """{"title":"Next week","dueAt":"${now.plus(7, ChronoUnit.DAYS)}"}""")
        val doneId = call("POST", "/api/tasks", user, """{"title":"Lab report"}""")
            .json()["task"]!!.jsonObject["id"]!!.jsonPrimitive.int
        call("PATCH", "/api/tasks/$doneId", user, """{"isDone":true}""")
        call("POST", "/api/sessions", user, """{"durationSeconds":1500}""")
        call("POST", "/api/sessions", user, """{"mode":"stopwatch","durationSeconds":600}""")

        val res = call("GET", "/api/dashboard?utcOffset=330", user)
        assertEquals(HttpStatusCode.OK, res.status)
        val d = res.json()
        assertEquals("Nimal Perera", d["fullName"]!!.jsonPrimitive.content)
        assertEquals(2100, d["focusedTodaySeconds"]!!.jsonPrimitive.int)
        assertEquals(1, d["tasksDueToday"]!!.jsonPrimitive.int)
        assertEquals(1, d["tasksDoneToday"]!!.jsonPrimitive.int)
        assertEquals("Overdue essay", d["upNext"]!!.jsonObject["title"]!!.jsonPrimitive.content)
        assertEquals(
            listOf("Overdue essay", "Lab report"),
            d["todayTasks"]!!.jsonArray.map { it.jsonObject["title"]!!.jsonPrimitive.content },
        )
    }

    @Test
    fun `new user gets an empty dashboard`() = dbTest { db ->
        val user = freshUser(db)
        val d = call("GET", "/api/dashboard", user).json()
        assertEquals(0, d["focusedTodaySeconds"]!!.jsonPrimitive.int)
        assertEquals(JsonNull, d["upNext"] ?: JsonNull)
        assertEquals(0, d["todayTasks"]!!.jsonArray.size)
    }
}
