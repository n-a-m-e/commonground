package commonground.server.data

import commonground.server.data.db.ServerDatabase
import java.sql.SQLException

/**
 * VM-only entry point. Never called on a retained database.
 * A fresh disposable database is provisioned by the existing NixOS module.
 */
fun main(args: Array<String>) {
    val phase = args.single()
    require(phase == "create" || phase == "verify")
    val driver = localPostgresDriver()
    try {
        val database = ServerDatabase(driver)
        val store = FixtureStore(database)
        if (phase == "create") {
            database.transaction { ServerDatabase.Schema.create(driver) }
            store.createEntityWithEvent("entity-1", "Fictional entity", "event-1", "Created")
            // Second insert fails due to duplicate event primary key; the first
            // insert in the same transaction must be rolled back as well.
            val failure = runCatching {
                store.createEntityWithEvent("rollback-entity", "Discard", "event-1", "Must not commit")
            }.exceptionOrNull()
            check(failure is SQLException && failure.sqlState == "23505")
            check(store.label("rollback-entity") == null)
            // Database-level referential integrity, independent of the Kotlin helper.
            val foreignKeyFailure = runCatching {
                database.fixtureQueries.insertEvent("orphan", "missing-entity", "Must not commit")
            }.exceptionOrNull()
            check(foreignKeyFailure is SQLException && foreignKeyFailure.sqlState == "23503")
        }
        check(store.label("entity-1") == "Fictional entity")
        check(store.description("event-1") == "Created")
        check(store.counts().let { (entities, events) -> entities.toLong() == 1L && events.toLong() == 1L })
        println("PostgreSQL SQLDelight fixture $phase passed")
    } finally {
        driver.close()
    }
}
