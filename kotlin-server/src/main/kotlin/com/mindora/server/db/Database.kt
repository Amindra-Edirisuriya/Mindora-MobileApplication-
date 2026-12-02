package com.mindora.server.db

import com.mindora.server.config.AppConfig
import com.zaxxer.hikari.HikariConfig
import com.zaxxer.hikari.HikariDataSource
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.sql.Connection
import java.sql.PreparedStatement
import java.sql.ResultSet
import java.sql.Timestamp
import java.sql.Types
import java.time.Instant
import javax.sql.DataSource

/** Small helper around a PostgreSQL connection pool using plain SQL. */
class Database(private val dataSource: DataSource) {

    /** Runs [block] on the IO thread pool with a pooled connection. */
    suspend fun <T> use(block: (Connection) -> T): T = withContext(Dispatchers.IO) {
        dataSource.connection.use(block)
    }

    suspend fun <T> query(sql: String, vararg params: Any?, map: (ResultSet) -> T): List<T> = use { conn ->
        conn.prepareStatement(sql).use { st ->
            st.bind(params)
            st.executeQuery().use { rs ->
                buildList { while (rs.next()) add(map(rs)) }
            }
        }
    }

    suspend fun <T> queryOne(sql: String, vararg params: Any?, map: (ResultSet) -> T): T? =
        query(sql, *params, map = map).firstOrNull()

    suspend fun update(sql: String, vararg params: Any?): Int = use { conn ->
        conn.prepareStatement(sql).use { st ->
            st.bind(params)
            st.executeUpdate()
        }
    }

    companion object {
        fun connect(config: AppConfig): Database {
            val hikari = HikariConfig().apply {
                jdbcUrl = "jdbc:postgresql://${config.dbHost}:${config.dbPort}/${config.dbName}"
                username = config.dbUser
                password = config.dbPassword
                maximumPoolSize = 5
                // Start even if PostgreSQL is not up yet; /api/health/db reports the problem.
                initializationFailTimeout = -1
            }
            return Database(HikariDataSource(hikari))
        }
    }
}

private fun PreparedStatement.bind(params: Array<out Any?>) {
    params.forEachIndexed { i, value ->
        val index = i + 1
        when (value) {
            null -> setNull(index, Types.NULL)
            is Instant -> setTimestamp(index, Timestamp.from(value))
            else -> setObject(index, value)
        }
    }
}

fun ResultSet.getInstant(column: String): Instant? = getTimestamp(column)?.toInstant()

fun ResultSet.getIntOrNull(column: String): Int? = getInt(column).takeUnless { wasNull() }
