package commonground.probe

import app.cash.sqldelight.async.coroutines.awaitCreate
import app.cash.sqldelight.async.coroutines.awaitAsList
import app.cash.sqldelight.coroutines.asFlow
import app.cash.sqldelight.driver.worker.WebWorkerDriver
import commonground.probe.db.ProbeDatabase
import commonground.data.LocalNoteRepository
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.withTimeout
import kotlinx.coroutines.launch
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map
import kotlin.js.js
import org.w3c.dom.Worker

private fun worker(): Worker = js("new Worker('./sqljs.worker.js')")
private fun mark(value: String): Unit = js("document.documentElement.dataset.sqlProbe = value")

fun main() {
    MainScope().launch {
        val driver = WebWorkerDriver(worker())
        try {
            ProbeDatabase.Schema.awaitCreate(driver)
            val db = ProbeDatabase(driver)
            val q = db.noteQueries
            val notes = LocalNoteRepository(db)
            notes.insert(2, "second")
            notes.insert(1, "first")
            check(notes.list().map { it.body } == listOf("first", "second"))
            val rolledBack = runCatching {
                q.transaction {
                    q.insertNote(3, "rollback")
                    error("probe rollback")
                }
            }
            check(rolledBack.exceptionOrNull()?.message == "probe rollback")
            check(q.allNotes().awaitAsList().map { it.id } == listOf(1L, 2L))
            check(notes.observeQuery().asFlow().map { it.awaitAsList() }.first().size == 2)
            // Observe the same query before and after a write; no sleeps or polling.
            withTimeout(10_000) {
                coroutineScope {
                    val initial = CompletableDeferred<Unit>()
                    val observed = async {
                        q.allNotes().asFlow().map { query ->
                            query.awaitAsList().map { it.id }
                        }.first { ids ->
                            if (ids == listOf(1L, 2L)) initial.complete(Unit)
                            ids == listOf(1L, 2L, 3L)
                        }
                    }
                    initial.await()
                    notes.insert(3, "third")
                    check(observed.await() == listOf(1L, 2L, 3L))
                }
            }
            mark("pass")
        } catch (error: Throwable) {
            mark("fail")
            throw error
        } finally {
            driver.close()
        }
    }
}
