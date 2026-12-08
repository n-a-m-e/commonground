package commonground.server

import commonground.core.ServiceContract
import io.ktor.http.HttpStatusCode
import io.ktor.server.application.Application
import io.ktor.server.engine.embeddedServer
import io.ktor.server.netty.Netty
import io.ktor.server.response.respondText
import io.ktor.server.routing.get
import io.ktor.server.routing.routing
import java.net.URI
import java.net.http.HttpClient
import java.net.http.HttpRequest
import java.net.http.HttpResponse
import java.time.Duration
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

// No proxy, credentials, user data or application authorisation endpoints yet.
fun Application.serverModule(matrixReady: suspend () -> Boolean) {
    routing {
        get(ServiceContract.HEALTH_PATH) {
            call.respondText(ServiceContract.HEALTH_RESPONSE)
        }
        get(ServiceContract.READY_PATH) {
            if (matrixReady()) call.respondText("ready")
            else call.respondText("not ready", status = HttpStatusCode.ServiceUnavailable)
        }
    }
}

private val http = HttpClient.newBuilder()
    .connectTimeout(Duration.ofSeconds(2)).build()

private suspend fun matrixReady(): Boolean = withContext(Dispatchers.IO) {
    try {
        val request = HttpRequest.newBuilder(
            URI.create("http://127.0.0.1:8008/_matrix/client/versions"))
            .timeout(Duration.ofSeconds(3)).build()
        http.send(request, HttpResponse.BodyHandlers.discarding()).statusCode() == 200
    } catch (_: java.io.IOException) {
        false
    }
}

fun main() {
    val host = System.getenv("CG_BIND_HOST") ?: "127.0.0.1"
    val port = System.getenv("CG_PORT")?.toInt() ?: 8080
    embeddedServer(Netty, host = host, port = port) {
        serverModule(::matrixReady)
    }.start(wait = true)
}
