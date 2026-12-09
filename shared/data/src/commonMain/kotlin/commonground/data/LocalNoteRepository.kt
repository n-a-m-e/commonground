package commonground.data

import app.cash.sqldelight.async.coroutines.awaitAsList
import commonground.probe.db.ProbeDatabase

/**
 * Shared local draft example, independent of UI and driver.
 * Never authoritative for server records or permissions.
 * The caller owns the database and driver lifecycle.
 */
class LocalNoteRepository(database: ProbeDatabase) {
    private val queries = database.noteQueries

    suspend fun insert(id: Long, body: String) { queries.insertNote(id, body) }
    suspend fun list() = queries.allNotes().awaitAsList()
    suspend fun delete(id: Long) { queries.deleteNote(id) }
    suspend fun archive(id: Long) { queries.archiveNote(id) }

    // SQLDelight's native invalidation mechanism; platforms adapt to Flow.
    fun observeQuery() = queries.allNotes()
}
