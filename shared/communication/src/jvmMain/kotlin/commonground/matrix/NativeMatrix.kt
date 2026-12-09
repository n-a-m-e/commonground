package commonground.matrix

import de.connect2x.trixnity.client.MatrixClient
import de.connect2x.trixnity.client.RepositoriesModule
import de.connect2x.trixnity.client.MediaStoreModule
import de.connect2x.trixnity.client.CryptoDriverModule
import de.connect2x.trixnity.client.create
import de.connect2x.trixnity.clientserverapi.client.MatrixClientAuthProviderData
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
    return withTorEngine(torClient, routeIsolation) { engine ->
        val api = MatrixClientServerApiClientImpl(
            baseUrl = homeserver,
            httpClientEngine = engine,
            httpClientConfig = { followRedirects = false },
        )
        try {
            use(api, engine)
        } finally {
            api.close()
        }
    }
}

/**
 * Native SDK lifecycle for a future authorised host. Trixnity owns the outbox,
 * sync, timeline, encryption and repositories. Supply reviewed platform modules
 * and gateway authentication; never substitute a direct HTTP engine.
 *
 * Not a permission gateway or a shipping application entry point.
 */
internal suspend fun <T> withNativeMessaging(
    torClient: Tor,
    routeIsolation: Isolation,
    repositories: RepositoriesModule,
    media: MediaStoreModule,
    crypto: CryptoDriverModule,
    authenticate: suspend (HttpClientEngine) -> MatrixClientAuthProviderData?,
    use: suspend (MatrixClient) -> T,
): T = withTorEngine(torClient, routeIsolation) { engine ->
    val client = MatrixClient.create(
        repositoriesModule = repositories,
        mediaStoreModule = media,
        cryptoDriverModule = crypto,
        authProviderData = authenticate(engine),
    ) {
        httpClientEngine = engine
        httpClientConfig = { followRedirects = false }
        storeTimelineEventContentUnencrypted = false
    }.getOrThrow()
    try {
        client.startSync()
        use(client)
    } finally {
        client.close()
    }
}

private suspend fun <T> withTorEngine(
    torClient: Tor,
    routeIsolation: Isolation,
    use: suspend (HttpClientEngine) -> T,
): T {
    val engine = TorEngine.create {
        this.tor = torClient
        this.isolation = routeIsolation
    }
    try {
        return use(engine)
    } finally {
        engine.close()
    }
}
