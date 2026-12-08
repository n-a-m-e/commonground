package example.app

import io.ktor.client.request.get
import io.ktor.client.statement.bodyAsText
import io.ktor.http.HttpStatusCode
import io.ktor.server.application.Application
import io.ktor.server.engine.embeddedServer
import io.ktor.server.netty.Netty
import io.ktor.server.testing.testApplication
import java.net.URI
import java.net.http.HttpClient
import java.net.http.HttpRequest
import java.net.http.HttpResponse
import java.time.Duration
import kotlinx.coroutines.runBlocking
import kotlin.test.Test
import kotlin.test.assertEquals

class KtorReferenceTest {
    @Test
    fun healthRoute() = testApplication {
        application { referenceModule() }
        val response = client.get("/health")
        assertEquals(HttpStatusCode.OK, response.status)
        assertEquals("Hello, Nix!", response.bodyAsText())
    }

    @Test
    fun missingRoute() = testApplication {
        application { referenceModule() }
        assertEquals(HttpStatusCode.NotFound, client.get("/not-found").status)
    }

    @Test
    fun realLoopbackServer() {
        val server = embeddedServer(Netty, host = "127.0.0.1", port = 0,
            module = Application::referenceModule)
        try {
            server.start(wait = false)
            val port = runBlocking { server.engine.resolvedConnectors() }.single().port
            val client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(10)).build()
            val request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:$port/health"))
                .timeout(Duration.ofSeconds(10)).build()
            val response = client.send(request, HttpResponse.BodyHandlers.ofString())
            assertEquals(200, response.statusCode())
            assertEquals("Hello, Nix!", response.body())
        } finally {
            server.stop(0, 1000)
        }
    }
}
