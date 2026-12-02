package com.mindora.server

import io.ktor.client.request.header
import io.ktor.client.request.put
import io.ktor.client.request.setBody
import io.ktor.http.ContentType
import io.ktor.http.HttpHeaders
import io.ktor.http.HttpStatusCode
import io.ktor.http.contentType
import io.ktor.server.testing.ApplicationTestBuilder
import kotlinx.serialization.json.boolean
import kotlinx.serialization.json.int
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlin.test.Test
import kotlin.test.assertEquals

class ProfileRoutesTest {

    private suspend fun ApplicationTestBuilder.putSettings(user: Int, body: String) =
        client.put("/api/settings") {
            header(HttpHeaders.Authorization, "Bearer ${nodeStyleToken(user)}")
            contentType(ContentType.Application.Json)
            setBody(body)
        }

    @Test
    fun `profile has defaults until settings are saved`() = dbTest { db ->
        val user = freshUser(db, name = "Nimal Perera", email = "nimal@uni.lk")
        val profile = call("GET", "/api/profile", user).json()
        assertEquals("Nimal Perera", profile["fullName"]!!.jsonPrimitive.content)
        assertEquals("nimal@uni.lk", profile["email"]!!.jsonPrimitive.content)
        assertEquals(25, profile["settings"]!!.jsonObject["focusMinutes"]!!.jsonPrimitive.int)

        assertEquals(HttpStatusCode.OK, putSettings(user, """{"focusMinutes":50,"darkMode":true}""").status)
        assertEquals(HttpStatusCode.OK, putSettings(user, """{"breakMinutes":10}""").status) // keeps earlier values

        val s = call("GET", "/api/profile", user).json()["settings"]!!.jsonObject
        assertEquals(50, s["focusMinutes"]!!.jsonPrimitive.int)
        assertEquals(10, s["breakMinutes"]!!.jsonPrimitive.int)
        assertEquals(true, s["darkMode"]!!.jsonPrimitive.boolean)
    }

    @Test
    fun `settings are validated`() = dbTest { db ->
        val user = freshUser(db)
        assertEquals(HttpStatusCode.BadRequest, putSettings(user, """{"focusMinutes":2}""").status)
        assertEquals(HttpStatusCode.BadRequest, putSettings(user, """{"breakMinutes":90}""").status)
    }

    @Test
    fun `display name can be changed`() = dbTest { db ->
        val user = freshUser(db)
        assertEquals(HttpStatusCode.OK, call("PATCH", "/api/profile", user, """{"fullName":"  Nimal P. "}""").status)
        assertEquals("Nimal P.", call("GET", "/api/profile", user).json()["fullName"]!!.jsonPrimitive.content)
        assertEquals(HttpStatusCode.BadRequest, call("PATCH", "/api/profile", user, """{"fullName":" "}""").status)
    }
}
