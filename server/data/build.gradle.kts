// PostgreSQL-specific data module. No SQLite rules or Matrix persistence here.
plugins {
    id("org.jetbrains.kotlin.jvm")
    id("app.cash.sqldelight")
    application
}

kotlin { jvmToolchain(21) }

dependencies {
    implementation(libs.sqldelight.jdbc.driver)
    implementation(libs.postgresql.jdbc)
    // pgJDBC's documented Unix-socket factory; no TCP listener or password.
    runtimeOnly(libs.junixsocket.common)
    runtimeOnly(libs.junixsocket.native.common)
}

sqldelight {
    databases {
        create("ServerDatabase") {
            packageName.set("commonground.server.data.db")
            dialect(libs.sqldelight.postgresql.dialect)
            deriveSchemaFromMigrations.set(true)
        }
    }
}

application {
    mainClass = "commonground.server.data.PostgresFixtureKt"
    applicationName = "commonground-postgres-fixture"
}
