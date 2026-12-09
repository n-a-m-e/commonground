package commonground.data

import app.cash.sqldelight.async.coroutines.awaitCreate
import app.cash.sqldelight.driver.worker.WebWorkerDriver
import commonground.probe.db.ProbeDatabase
import kotlin.js.js
import org.w3c.dom.Worker

private fun worker(): Worker = js("new Worker('./sqljs.worker.js')")

/** Disposable browser-local SQL database. Not durable storage or server authority. */
class BrowserLocalNotes internal constructor(
    private val driver: WebWorkerDriver,
    val database: ProbeDatabase,
) {
    val notes = LocalNoteRepository(database)
    fun close() = driver.close()
}

suspend fun openBrowserLocalNotes(): BrowserLocalNotes {
    val driver = WebWorkerDriver(worker())
    try {
        ProbeDatabase.Schema.awaitCreate(driver)
        return BrowserLocalNotes(driver, ProbeDatabase(driver))
    } catch (failure: Throwable) {
        driver.close()
        throw failure
    }
}
