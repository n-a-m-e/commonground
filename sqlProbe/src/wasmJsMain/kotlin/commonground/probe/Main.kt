package commonground.probe

import app.cash.sqldelight.async.coroutines.awaitCreate
import app.cash.sqldelight.async.coroutines.awaitAsList
import app.cash.sqldelight.coroutines.asFlow
import app.cash.sqldelight.driver.worker.WebWorkerDriver
import commonground.probe.db.ProbeDatabase
import kotlinx.coroutines.MainScope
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
            val q = ProbeDatabase(driver).noteQueries
            q.insertNote(2, "second")
            q.insertNote(1, "first")
            check(q.allNotes().awaitAsList().map { it.body } == listOf("first", "second"))
            val rolledBack = runCatching {
                q.transaction {
                    q.insertNote(3, "rollback")
                    error("probe rollback")
                }
            }
            check(rolledBack.exceptionOrNull()?.message == "probe rollback")
            check(q.allNotes().awaitAsList().map { it.id } == listOf(1L, 2L))
            check(q.allNotes().asFlow().map { it.awaitAsList() }.first().size == 2)
            mark("pass")
        } catch (error: Throwable) {
            mark("fail")
            throw error
        } finally {
            driver.close()
        }
    }
}
