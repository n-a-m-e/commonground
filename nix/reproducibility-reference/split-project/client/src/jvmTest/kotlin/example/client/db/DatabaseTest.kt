package example.client.db

import app.cash.sqldelight.driver.jdbc.sqlite.JdbcSqliteDriver
import java.nio.file.Files
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith

class DatabaseTest {
    @Test
    fun generatedQueriesAndTransactionRollback() {
        val driver = JdbcSqliteDriver(JdbcSqliteDriver.IN_MEMORY)
        try {
            ReferenceDatabase.Schema.create(driver)
            val queries = ReferenceDatabase(driver).noteQueries
            queries.insertNote(2, "second")
            queries.insertNote(1, "first")
            assertEquals(listOf("first", "second"), queries.allNotes().executeAsList().map { it.body })
            assertFailsWith<IllegalStateException> {
                queries.transaction {
                    queries.insertNote(3, "rolled back")
                    error("rollback")
                }
            }
            assertEquals(listOf(1L, 2L), queries.allNotes().executeAsList().map { it.id })
            queries.deleteNote(1)
            assertEquals("second", queries.allNotes().executeAsOne().body)
        } finally {
            driver.close()
        }
    }

    @Test
    fun persistsAfterReopening() {
        val dir = Files.createTempDirectory("reference-sqlite")
        val file = dir.resolve("reference.db")
        try {
            val first = JdbcSqliteDriver("jdbc:sqlite:$file")
            try {
                ReferenceDatabase.Schema.create(first)
                ReferenceDatabase(first).noteQueries.insertNote(1, "persisted")
            } finally {
                first.close()
            }
            val second = JdbcSqliteDriver("jdbc:sqlite:$file")
            try {
                assertEquals("persisted", ReferenceDatabase(second).noteQueries.allNotes().executeAsOne().body)
            } finally {
                second.close()
            }
        } finally {
            Files.deleteIfExists(file)
            Files.deleteIfExists(dir)
        }
    }
}
