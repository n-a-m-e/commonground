package commonground.server.data

import app.cash.sqldelight.driver.jdbc.asJdbcDriver
import commonground.server.data.db.ServerDatabase
import org.postgresql.ds.PGSimpleDataSource

/**
 * Local peer-authenticated PostgreSQL connection. The NixOS service must run
 * as commonground; no password, TCP listener, custom driver or fallback.
 * The caller owns the driver. Do not pass request-controlled connection settings.
 */
fun localPostgresDriver() = PGSimpleDataSource().apply {
    setServerNames(arrayOf("localhost"))
    setDatabaseName("commonground")
    setUser("commonground")
    setSocketFactory("org.newsclub.net.unix.AFUNIXSocketFactory\$FactoryArg")
    setSocketFactoryArg("/run/postgresql/.s.PGSQL.5432")
    setSslMode("disable")
    setConnectTimeout(5)
}.asJdbcDriver()

/** Minimal generated-query example. No implied application Permission grant. */
class FixtureStore(private val db: ServerDatabase) {
    private val queries = db.fixtureQueries

    fun createEntityWithEvent(entityId: String, label: String, eventId: String, description: String) {
        db.transaction {
            queries.insertEntity(entityId, label)
            queries.insertEvent(eventId, entityId, description)
        }
    }

    fun label(entityId: String) = queries.entityLabel(entityId).executeAsOneOrNull()
    fun description(eventId: String) = queries.eventDescription(eventId).executeAsOneOrNull()
    fun counts() = queries.entityCount().executeAsOne() to queries.eventCount().executeAsOne()
}
