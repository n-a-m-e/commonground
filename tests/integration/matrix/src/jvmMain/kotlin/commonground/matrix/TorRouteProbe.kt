package commonground.matrix

import de.connect2x.trixnity.clientserverapi.client.MatrixClientServerApiClientImpl
import io.github.androidpoet.tor.Isolation
import io.github.androidpoet.tor.Tor
import io.github.androidpoet.tor.TorConfig
import io.github.androidpoet.tor.ktor.TorEngine
import io.ktor.client.HttpClient
import io.ktor.client.request.get
import io.ktor.client.statement.bodyAsText
import io.ktor.http.HttpStatusCode
import io.ktor.http.Url
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.boolean
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import java.nio.file.Files

/** Explicitly network-enabled candidate, no accounts, private data or production endpoints. */
fun main() = runBlocking<Unit> {
    val directory = Files.createTempDirectory("cg-tor-route")
    try {
        Tor(TorConfig(dataDirectory = directory.toString())).use { tor ->
            val engine = TorEngine.create {
                this.tor = tor
                isolation = Isolation("fictional-route-probe")
            }
            try {
                val http = HttpClient(engine) { followRedirects = false }
                try {
                    withTimeout(240_000) {
                        val response = http.get("https://check.torproject.org/api/ip")
                        check(response.status == HttpStatusCode.OK)
                        check(Json.parseToJsonElement(response.bodyAsText()).jsonObject["IsTor"]?.jsonPrimitive?.boolean == true) {
                            "Tor Project did not confirm Tor routing"
                        }
                        // Do not print the returned IP or response body.
                        println("Upstream Tor engine: public exit verified")
                        val matrix = MatrixClientServerApiClientImpl(
                            baseUrl = Url("https://matrix.org"),
                            httpClientEngine = engine,
                            httpClientConfig = { followRedirects = false },
                        )
                        try {
                            check(matrix.server.getVersions().getOrThrow().versions.isNotEmpty())
                            println("Trixnity: unauthenticated versions response through upstream Tor engine verified")
                        } finally {
                            matrix.close()
                        }
                    }
                } finally {
                    http.close()
                }
            } finally {
                engine.close()
            }
        }
    } finally {
        directory.toFile().deleteRecursively()
    }
}
