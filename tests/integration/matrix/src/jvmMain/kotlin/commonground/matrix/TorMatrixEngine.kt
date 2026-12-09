package commonground.matrix

import de.connect2x.trixnity.clientserverapi.client.MatrixClientServerApiClientImpl
import io.ktor.http.Url
import io.ktor.client.engine.HttpClientEngine
import io.ktor.client.engine.okhttp.OkHttp
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.Proxy
import java.util.concurrent.TimeUnit

/** Candidate transport: explicitly configured loopback Tor SOCKS, never a default engine. */
private fun torMatrixEngine(port: Int): HttpClientEngine {
    require(port in 1..65535)
    val proxyAddress = InetSocketAddress(InetAddress.getByAddress(byteArrayOf(127, 0, 0, 1)), port)
    return OkHttp.create {
        config {
            proxy(Proxy(Proxy.Type.SOCKS, proxyAddress))
            followRedirects(false)
            followSslRedirects(false)
            retryOnConnectionFailure(false)
            connectTimeout(3, TimeUnit.SECONDS)
            readTimeout(3, TimeUnit.SECONDS)
            writeTimeout(3, TimeUnit.SECONDS)
        }
    }
}

/** Only construction path for this candidate's real HTTP transport. */
suspend fun <T> withTorMatrixClient(
    baseUrl: Url,
    port: Int,
    block: suspend (MatrixClientServerApiClientImpl) -> T,
): T {
    val engine = torMatrixEngine(port)
    try {
        val client = MatrixClientServerApiClientImpl(
            baseUrl = baseUrl,
            httpClientEngine = engine,
            httpClientConfig = { followRedirects = false },
        )
        try {
            return block(client)
        } finally {
            client.close()
        }
    } finally {
        engine.close()
    }
}
