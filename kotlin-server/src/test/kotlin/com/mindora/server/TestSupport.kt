package com.mindora.server

import com.auth0.jwt.JWT
import com.auth0.jwt.algorithms.Algorithm
import com.mindora.server.db.Database
import io.ktor.server.testing.ApplicationTestBuilder
import io.ktor.server.testing.testApplication
import org.postgresql.ds.PGSimpleDataSource
import java.util.Date

const val TEST_SECRET = "test-secret"

/** Signs a token exactly like the Node.js backend: jwt.sign({ userId }, secret, { expiresIn: '1h' }). */
fun nodeStyleToken(userId: Int, secret: String = TEST_SECRET, expiresInMs: Long = 3_600_000): String =
    JWT.create()
        .withClaim("userId", userId)
        .withIssuedAt(Date())
        .withExpiresAt(Date(System.currentTimeMillis() + expiresInMs))
        .sign(Algorithm.HMAC256(secret))

/**
 * Database for tests. When MINDORA_TEST_DB_URL is set (for example
 * jdbc:postgresql://localhost:5499/mindora?user=mindora), tests use that database.
 * Otherwise this returns a data source that is never connected, which is fine for
 * tests that don't touch the database.
 */
fun testDatabase(): Database {
    val ds = PGSimpleDataSource()
    System.getenv("MINDORA_TEST_DB_URL")?.let { ds.setURL(it) }
    return Database(ds)
}

val hasTestDb: Boolean get() = !System.getenv("MINDORA_TEST_DB_URL").isNullOrBlank()

/** Empties every table, then creates one user and returns its id. Needs MINDORA_TEST_DB_URL. */
suspend fun freshUser(db: Database, name: String = "Nimal Perera", email: String = "nimal@uni.lk"): Int {
    db.update("TRUNCATE users, tasks, focus_sessions, user_settings RESTART IDENTITY CASCADE")
    return db.queryOne(
        "INSERT INTO users (full_name, email, password_hash) VALUES (?, ?, 'x') RETURNING id",
        name,
        email,
    ) { it.getInt("id") }!!
}

/** Runs a test only when a test database is configured; otherwise it is skipped. */
fun dbTest(block: suspend ApplicationTestBuilder.(db: Database) -> Unit) {
    if (!hasTestDb) {
        println("Skipped: set MINDORA_TEST_DB_URL to run database tests")
        return
    }
    val db = testDatabase()
    mindoraTest(db) { block(db) }
}

fun mindoraTest(db: Database = testDatabase(), block: suspend ApplicationTestBuilder.() -> Unit) =
    testApplication {
        application { mindoraModule(TEST_SECRET, db) }
        block()
    }
