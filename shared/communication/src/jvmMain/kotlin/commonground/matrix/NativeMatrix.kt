package commonground.matrix

import de.connect2x.trixnity.clientserverapi.client.MatrixClientServerApiClientImpl
import io.github.androidpoet.tor.Isolation
import io.github.androidpoet.tor.Tor
import io.github.androidpoet.tor.ktor.TorEngine
import io.ktor.client.engine.HttpClientEngine
import io.ktor.http.Url

/**
 * Native communication entry point. The caller owns Tor and its data directory.
 * No alternative HTTP engine or direct network fallback is available here.
 * Authentication, permission gateway, SDK persistence and E2EE remain separate gates.
 */
suspend fun <T> withNativeMatrix(
    torClient: Tor,
    routeIsolation: Isolation,
    homeserver: Url,
    use: suspend (MatrixClientServerApiClientImpl, HttpClientEngine) -> T,
): T {
    val engine = TorEngine.create {
        this.tor = torClient
        this.isolation = routeIsolation
    }
    try {
        val api = MatrixClientServerApiClientImpl(
            baseUrl = homeserver,
            httpClientEngine = engine,
            httpClientConfig = { followRedirects = false },
        )
        try {
            return use(api, engine)
        } finally {
            api.close()
        }
    } finally {
        engine.close()
    }
}
