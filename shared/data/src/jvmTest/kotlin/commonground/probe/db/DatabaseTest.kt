package commonground.probe.db

import app.cash.sqldelight.async.coroutines.awaitAsList
import app.cash.sqldelight.async.coroutines.awaitAsOne
import app.cash.sqldelight.async.coroutines.synchronous
import app.cash.sqldelight.driver.jdbc.sqlite.JdbcSqliteDriver
import commonground.data.LocalNoteRepository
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
            ProbeDatabase.Schema.synchronous().create(driver)
            val db = ProbeDatabase(driver)
            val queries = db.noteQueries
            val notes = LocalNoteRepository(db)
            notes.insert(2, "second")
            notes.insert(1, "first")
            assertEquals(listOf("first", "second"), notes.list().map { it.body })
            assertFailsWith<IllegalStateException> {
                val owner = Thread.currentThread()
                queries.transaction {
                    queries.insertNote(3, "rolled back")
                    delay(1)
                    assertEquals(owner, Thread.currentThread())
                    error("rollback")
                }
            }
            assertEquals(listOf(1L, 2L), queries.allNotes().awaitAsList().map { it.id })
            notes.delete(1)
            assertEquals("second", queries.allNotes().awaitAsOne().body)
        } finally { driver.close() }
    }

    @Test
    fun persistsAfterReopening() = runBlocking<Unit> {
        val dir = Files.createTempDirectory("probe-sqlite")
        val file = dir.resolve("probe.db")
        try {
            val first = JdbcSqliteDriver("jdbc:sqlite:$file")
            try {
                ProbeDatabase.Schema.synchronous().create(first)
                LocalNoteRepository(ProbeDatabase(first)).insert(1, "persisted")
            } finally { first.close() }
            val second = JdbcSqliteDriver("jdbc:sqlite:$file")
            try {
                assertEquals("persisted", LocalNoteRepository(ProbeDatabase(second)).list().single().body)
            } finally { second.close() }
        } finally { Files.deleteIfExists(file); Files.deleteIfExists(dir) }
    }

    @Test
    fun migratesVersionOneDatabaseAndPreservesData() = runBlocking<Unit> {
        assertEquals(2L, ProbeDatabase.Schema.version)
        val dir = Files.createTempDirectory("probe-migration")
        val file = dir.resolve("probe.db")
        val url = "jdbc:sqlite:$file"
        try {
            val old = JdbcSqliteDriver(url)
            try {
                old.execute(null, "CREATE TABLE note (id INTEGER NOT NULL PRIMARY KEY, body TEXT NOT NULL)", 0)
                old.execute(null, "INSERT INTO note VALUES (7, 'legacy note')", 0)
                old.execute(null, "PRAGMA user_version = 1", 0)
            } finally { old.close() }
            val upgraded = JdbcSqliteDriver(url, schema = ProbeDatabase.Schema.synchronous())
            try {
                val queries = ProbeDatabase(upgraded).noteQueries
                val legacy = queries.allNotes().awaitAsOne()
                assertEquals(7L, legacy.id)
                assertEquals("legacy note", legacy.body)
                assertEquals(0L, legacy.archived)
                queries.archiveNote(7)
                queries.insertNote(8, "new note")
                assertEquals(listOf(1L, 0L), queries.allNotes().awaitAsList().map { it.archived })
            } finally { upgraded.close() }
            val reopened = JdbcSqliteDriver(url, schema = ProbeDatabase.Schema.synchronous())
            try {
                val notes = ProbeDatabase(reopened).noteQueries.allNotes().awaitAsList()
                assertEquals(listOf("legacy note", "new note"), notes.map { it.body })
                assertEquals(listOf(1L, 0L), notes.map { it.archived })
            } finally { reopened.close() }
            val fresh = JdbcSqliteDriver(JdbcSqliteDriver.IN_MEMORY)
            try {
                ProbeDatabase.Schema.synchronous().create(fresh)
                val queries = ProbeDatabase(fresh).noteQueries
                queries.insertNote(1, "fresh")
                assertEquals(0L, queries.allNotes().awaitAsOne().archived)
            } finally { fresh.close() }
        } finally { Files.deleteIfExists(file); Files.deleteIfExists(dir) }
    }
}
