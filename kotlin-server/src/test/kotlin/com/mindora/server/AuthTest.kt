package com.mindora.server

import io.ktor.client.request.get
import io.ktor.client.request.header
import io.ktor.client.statement.bodyAsText
import io.ktor.http.HttpHeaders
import io.ktor.http.HttpStatusCode
import kotlin.test.Test
import kotlin.test.assertContains
import kotlin.test.assertEquals

class AuthTest {

    @Test
    fun `server root responds`() = mindoraTest {
        val res = client.get("/")
        assertEquals(HttpStatusCode.OK, res.status)
    }

    @Test
    fun `protected route rejects missing token`() = mindoraTest {
        val res = client.get("/api/me")
        assertEquals(HttpStatusCode.Unauthorized, res.status)
        assertContains(res.bodyAsText(), "\"success\":false")
    }

    @Test
    fun `accepts a token signed the way the Node backend signs it`() = mindoraTest {
        val res = client.get("/api/me") {
            header(HttpHeaders.Authorization, "Bearer ${nodeStyleToken(42)}")
        }
        assertEquals(HttpStatusCode.OK, res.status)
        assertContains(res.bodyAsText(), "\"userId\":42")
    }

    @Test
    fun `rejects a token signed with another secret`() = mindoraTest {
        val res = client.get("/api/me") {
            header(HttpHeaders.Authorization, "Bearer ${nodeStyleToken(42, secret = "wrong")}")
        }
        assertEquals(HttpStatusCode.Unauthorized, res.status)
    }

    @Test
    fun `rejects an expired token`() = mindoraTest {
        val res = client.get("/api/me") {
            header(HttpHeaders.Authorization, "Bearer ${nodeStyleToken(42, expiresInMs = -60_000)}")
        }
        assertEquals(HttpStatusCode.Unauthorized, res.status)
    }
}
