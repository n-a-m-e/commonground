package commonground.matrix

import de.connect2x.trixnity.clientserverapi.client.MatrixClientAuthProviderData
import de.connect2x.trixnity.clientserverapi.client.MatrixClientServerApiClient
import de.connect2x.trixnity.clientserverapi.client.MatrixClientServerApiClientImpl
import de.connect2x.trixnity.clientserverapi.client.classicLoginWithPassword
import de.connect2x.trixnity.clientserverapi.client.useApi
import de.connect2x.trixnity.clientserverapi.model.authentication.IdentifierType
import de.connect2x.trixnity.clientserverapi.model.room.CreateRoom
import de.connect2x.trixnity.core.model.EventId
import de.connect2x.trixnity.core.model.RoomId
import de.connect2x.trixnity.core.model.UserId
import de.connect2x.trixnity.core.model.events.m.room.CreateEventContent
import de.connect2x.trixnity.core.model.events.m.room.RoomMessageEventContent
import io.ktor.client.engine.java.Java
import io.ktor.http.Url
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import java.nio.file.Files
import java.nio.file.Path
import kotlin.time.Duration.Companion.seconds

// Only this disposable VM fixture uses loopback HTTP. No endpoint argument,
// production credentials, media, E2EE claim or fallback in native client code.
private val baseUrl = Url("http://127.0.0.1:8008")
private val state = Path.of("/tmp/commonground-sdk-messaging-fixture")
private const val message = "fictional integration message"

private suspend fun <T> asFixtureUser(
    name: String,
    use: suspend (MatrixClientServerApiClient) -> T,
): T {
    require(name in setOf("alice", "bob", "charlie"))
    val engine = Java.create()
    try {
        val auth = MatrixClientAuthProviderData.classicLoginWithPassword(
            baseUrl = baseUrl,
            identifier = IdentifierType.User(name),
            password = "fixture-$name-password",
            httpClientEngine = engine,
            httpClientConfig = { followRedirects = false },
        ).getOrThrow()
        return auth.useApi(httpClientEngine = engine, httpClientConfig = { followRedirects = false }) { api ->
            check(api.authentication.whoAmI().getOrThrow().userId == UserId("@$name:commonground.test"))
            try {
                use(api)
            } finally {
                api.authentication.logout().getOrThrow()
            }
        }
    } finally {
        engine.close()
    }
}

private suspend fun assertReceived(api: MatrixClientServerApiClient, room: RoomId, event: EventId) {
    val received = api.room.getEvent(room, event).getOrThrow()
    check(received.id == event)
    check(received.sender == UserId("@alice:commonground.test"))
    check((received.content as? RoomMessageEventContent.Text)?.body == message)
}

private suspend fun createFixture() {
    val engine = Java.create()
    try {
        MatrixClientServerApiClientImpl(baseUrl = baseUrl, httpClientEngine = engine,
            httpClientConfig = { followRedirects = false }).use { unauthenticated ->
            check(unauthenticated.authentication.whoAmI().isFailure)
        }
    } finally { engine.close() }
    asFixtureUser("alice") { alice ->
        val room = alice.room.createRoom(
            invite = setOf(UserId("@bob:commonground.test")),
            creationContent = CreateEventContent(federate = false),
            preset = CreateRoom.Request.Preset.PRIVATE,
        ).getOrThrow()
        asFixtureUser("bob") { bob ->
            check(bob.room.joinRoom(room).getOrThrow() == room)
            val since = bob.sync.sync().getOrThrow().nextBatch
            val content = RoomMessageEventContent.Text(message)
            val event = alice.room.sendMessageEvent(room, content, txnId = "fixture-1").getOrThrow()
            check(alice.room.sendMessageEvent(room, content, txnId = "fixture-1").getOrThrow() == event)
            val sync = bob.sync.sync(since = since, timeout = 10.seconds).getOrThrow()
            check(sync.room?.join?.get(room)?.timeline?.events.orEmpty().any {
                it.id == event && (it.content as? RoomMessageEventContent.Text)?.body == message
            })
            assertReceived(bob, room, event)
            asFixtureUser("charlie") { outsider ->
                check(outsider.room.getEvent(room, event).isFailure)
                check(outsider.room.sendMessageEvent(room, content, txnId = "outsider-1").isFailure)
            }
            Files.write(state, listOf(room.full, event.full))
        }
    }
    println("Trixnity authenticated private room, send, idempotent retry, sync and outsider rejection passed")
}

private suspend fun verifyFixture() {
    val (room, event) = Files.readAllLines(state)
    asFixtureUser("bob") { assertReceived(it, RoomId(room), EventId(event)) }
    println("Trixnity message survives PostgreSQL and Synapse restart")
}

fun main(args: Array<String>) = runBlocking {
    withTimeout(90_000) {
        when (args.single()) {
            "create" -> createFixture()
            "verify" -> verifyFixture()
            else -> error("Unknown fixture phase")
        }
    }
}
