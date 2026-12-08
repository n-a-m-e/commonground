package commonground.matrix

import de.connect2x.trixnity.client.MatrixClient
import de.connect2x.trixnity.clientserverapi.client.MatrixClientServerApiClient
import io.ktor.client.engine.mock.MockEngine
import io.ktor.client.engine.mock.respond
import io.ktor.http.*
import kotlinx.coroutines.withTimeout

/** No real network, user credentials, homeserver or cryptographic claims. */
object MatrixProbe {
    suspend fun versions() {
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
        val client = MatrixClientServerApiClient.create(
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
        val client = MatrixClientServerApiClient.create(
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
