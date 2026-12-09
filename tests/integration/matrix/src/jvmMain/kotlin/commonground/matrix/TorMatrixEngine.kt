package commonground.matrix

import io.ktor.client.engine.HttpClientEngine
import io.ktor.client.engine.okhttp.OkHttp
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.Proxy
import java.util.concurrent.TimeUnit

/** Candidate transport: explicitly configured loopback Tor SOCKS, never a default engine. */
fun torMatrixEngine(port: Int): HttpClientEngine {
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
