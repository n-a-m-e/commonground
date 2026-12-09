package commonground.matrix

import de.connect2x.trixnity.core.model.events.m.room.RoomMessageEventContent
import kotlinx.serialization.json.Json
import kotlinx.serialization.serializer
import de.connect2x.trixnity.client.MatrixClient
import de.connect2x.trixnity.clientserverapi.client.MatrixClientServerApiClientImpl
import io.ktor.client.engine.mock.MockEngine
import io.ktor.client.engine.mock.respond
import io.ktor.http.*
import kotlinx.coroutines.withTimeout

/** No real network, user credentials, homeserver or cryptographic claims. */
object MatrixProbe {
    suspend fun versions() {
        // Keep the actual custom serializer reachable in optimized Wasm.
        // Check the compiler-generated lookup as well as real content decoding;
        // do not replace or narrow Trixnity's default event mappings.
        val roomMessage = """{"msgtype":"m.text","body":"fictional"}"""
        check(Json.decodeFromString(RoomMessageEventContent.Serializer, roomMessage).body == "fictional")
        check(Json.decodeFromString(serializer<RoomMessageEventContent>(), roomMessage).body == "fictional")
        // Also resolve the high-level SDK type, not only the low-level API module.
        check(MatrixClient::class.simpleName == "MatrixClient")
        var requests = 0
        val engine = MockEngine { request ->
            requests++
            check(request.method == HttpMethod.Get)
            check(request.url.host == "matrix.invalid")
            check(request.url.encodedPath == "/_matrix/client/versions")
            respond(
                content = """{"versions":["v1.11"],"unstable_features":{"probe":true}}""",
                status = HttpStatusCode.OK,
                headers = headersOf(HttpHeaders.ContentType, ContentType.Application.Json.toString()),
            )
        }
        val client = MatrixClientServerApiClientImpl(
            baseUrl = Url("https://matrix.invalid"),
            httpClientEngine = engine,
        )
        try {
            val result = withTimeout(10_000) { client.server.getVersions().getOrThrow() }
            check(result.versions == listOf("v1.11"))
            check(result.unstableFeatures["probe"] == true)
            check(requests == 1)
        } finally {
            client.close()
            engine.close()
        }
    }

    suspend fun serverError() {
        val engine = MockEngine { request ->
            check(request.url.host == "matrix.invalid")
            check(request.url.encodedPath == "/_matrix/client/versions")
            respond(
                content = """{"errcode":"M_FORBIDDEN","error":"probe rejection"}""",
                status = HttpStatusCode.Forbidden,
                headers = headersOf(HttpHeaders.ContentType, ContentType.Application.Json.toString()),
            )
        }
        val client = MatrixClientServerApiClientImpl(
            baseUrl = Url("https://matrix.invalid"),
            httpClientEngine = engine,
        )
        try {
            check(withTimeout(10_000) { client.server.getVersions() }.isFailure)
        } finally {
            client.close()
            engine.close()
        }
    }
}
