package example.client.db

import app.cash.sqldelight.async.coroutines.awaitAsList
import app.cash.sqldelight.async.coroutines.awaitAsOne
import app.cash.sqldelight.async.coroutines.synchronous
import app.cash.sqldelight.driver.jdbc.sqlite.JdbcSqliteDriver
import kotlinx.coroutines.delay
import kotlinx.coroutines.runBlocking
import java.nio.file.Files
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith

class DatabaseTest {
    @Test
    fun generatedQueriesAndTransactionRollback() = runBlocking<Unit> {
        val driver = JdbcSqliteDriver(JdbcSqliteDriver.IN_MEMORY)
        try {
            ReferenceDatabase.Schema.synchronous().create(driver)
            val queries = ReferenceDatabase(driver).noteQueries
            queries.insertNote(2, "second")
            queries.insertNote(1, "first")
            assertEquals(listOf("first", "second"), queries.allNotes().awaitAsList().map { it.body })
            assertFailsWith<IllegalStateException> {
                // runBlocking confines this fixture to its calling thread; JDBC transactions are thread-local.
                val owner = Thread.currentThread()
                queries.transaction {
                    queries.insertNote(3, "rolled back")
                    delay(1)
                    assertEquals(owner, Thread.currentThread())
                    error("rollback")
                }
            }
            assertEquals(listOf(1L, 2L), queries.allNotes().awaitAsList().map { it.id })
            queries.deleteNote(1)
            assertEquals("second", queries.allNotes().awaitAsOne().body)
        } finally {
            driver.close()
        }
    }

    @Test
    fun persistsAfterReopening() = runBlocking<Unit> {
        val dir = Files.createTempDirectory("reference-sqlite")
        val file = dir.resolve("reference.db")
        try {
            val first = JdbcSqliteDriver("jdbc:sqlite:$file")
            try {
                ReferenceDatabase.Schema.synchronous().create(first)
                ReferenceDatabase(first).noteQueries.insertNote(1, "persisted")
            } finally {
                first.close()
            }
            val second = JdbcSqliteDriver("jdbc:sqlite:$file")
            try {
                assertEquals("persisted", ReferenceDatabase(second).noteQueries.allNotes().awaitAsOne().body)
            } finally {
                second.close()
            }
        } finally {
            Files.deleteIfExists(file)
            Files.deleteIfExists(dir)
        }
    }
    @Test
    fun migratesVersionOneDatabaseAndPreservesData() = runBlocking<Unit> {
        assertEquals(2L, ReferenceDatabase.Schema.version)
        val dir = Files.createTempDirectory("reference-migration")
        val file = dir.resolve("reference.db")
        val url = "jdbc:sqlite:$file"
        try {
            // Recreate the previously verified v1 schema and stored data.
            val old = JdbcSqliteDriver(url)
            try {
                old.execute(null, "CREATE TABLE note (id INTEGER NOT NULL PRIMARY KEY, body TEXT NOT NULL)", 0)
                old.execute(null, "INSERT INTO note VALUES (7, 'legacy note')", 0)
                old.execute(null, "PRAGMA user_version = 1", 0)
            } finally {
                old.close()
            }

            // Native SQLDelight driver handles PRAGMA user_version and migration.
            val upgraded = JdbcSqliteDriver(url, schema = ReferenceDatabase.Schema.synchronous())
            try {
                val queries = ReferenceDatabase(upgraded).noteQueries
                val legacy = queries.allNotes().awaitAsOne()
                assertEquals(7L, legacy.id)
                assertEquals("legacy note", legacy.body)
                assertEquals(0L, legacy.archived)
                queries.archiveNote(7)
                queries.insertNote(8, "new note")
                assertEquals(listOf(1L, 0L), queries.allNotes().awaitAsList().map { it.archived })
            } finally {
                upgraded.close()
            }

            // Opening again must not rerun the ALTER TABLE migration.
            val reopened = JdbcSqliteDriver(url, schema = ReferenceDatabase.Schema.synchronous())
            try {
                val notes = ReferenceDatabase(reopened).noteQueries.allNotes().awaitAsList()
                assertEquals(listOf("legacy note", "new note"), notes.map { it.body })
                assertEquals(listOf(1L, 0L), notes.map { it.archived })
            } finally {
                reopened.close()
            }

            // The current fresh schema must have the same column default.
            val fresh = JdbcSqliteDriver(JdbcSqliteDriver.IN_MEMORY)
            try {
                ReferenceDatabase.Schema.synchronous().create(fresh)
                val queries = ReferenceDatabase(fresh).noteQueries
                queries.insertNote(1, "fresh")
                assertEquals(0L, queries.allNotes().awaitAsOne().archived)
            } finally {
                fresh.close()
            }
        } finally {
            Files.deleteIfExists(file)
            Files.deleteIfExists(dir)
        }
    }
}
