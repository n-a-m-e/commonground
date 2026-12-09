package commonground.matrix

import io.github.androidpoet.tor.Isolation
import io.github.androidpoet.tor.Tor
import io.github.androidpoet.tor.TorConfig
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
            withNativeMatrix(tor, Isolation("fictional-route-probe"), Url("https://matrix.org")) { matrix, engine ->
                val http = HttpClient(engine) { followRedirects = false }
                try {
                    withTimeout(240_000) {
                        val response = http.get("https://check.torproject.org/api/ip")
                        check(response.status == HttpStatusCode.OK)
                        check(Json.parseToJsonElement(response.bodyAsText()).jsonObject["IsTor"]?.jsonPrimitive?.boolean == true) {
                            "Tor Project did not confirm Tor routing"
                        }
                        println("Upstream Tor engine: public exit verified")
                        check(matrix.server.getVersions().getOrThrow().versions.isNotEmpty())
                        println("Trixnity: unauthenticated versions response through upstream Tor engine verified")
                    }
                } finally {
                    http.close()
                }
            }
        }
    } finally {
        directory.toFile().deleteRecursively()
    }
}
