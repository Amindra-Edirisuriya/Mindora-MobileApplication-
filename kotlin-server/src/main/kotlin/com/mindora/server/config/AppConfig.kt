package com.mindora.server.config

import io.github.cdimascio.dotenv.dotenv

/**
 * Server settings.
 *
 * Values are read in this order (first one wins):
 *   1. real environment variables
 *   2. kotlin-server/.env
 *   3. backend/.env  (the Node.js backend's file, so DB + JWT secret are shared)
 */
data class AppConfig(
    val port: Int,
    val dbHost: String,
    val dbPort: Int,
    val dbName: String,
    val dbUser: String,
    val dbPassword: String,
    val jwtSecret: String,
) {
    companion object {
        fun load(): AppConfig {
            val own = dotenv { directory = "."; ignoreIfMissing = true }
            val node = dotenv { directory = "../backend"; ignoreIfMissing = true }

            fun read(key: String): String? =
                System.getenv(key)?.takeIf { it.isNotBlank() }
                    ?: own[key, null]?.takeIf { it.isNotBlank() }
                    ?: node[key, null]?.takeIf { it.isNotBlank() }

            fun required(key: String): String =
                read(key) ?: error("Missing $key. Set it in backend/.env or kotlin-server/.env")

            return AppConfig(
                port = read("KOTLIN_PORT")?.toInt() ?: 8080,
                dbHost = required("DB_HOST"),
                dbPort = read("DB_PORT")?.toInt() ?: 5432,
                dbName = required("DB_NAME"),
                dbUser = required("DB_USER"),
                dbPassword = required("DB_PASSWORD"),
                jwtSecret = required("JWT_SECRET"),
            )
        }
    }
}
