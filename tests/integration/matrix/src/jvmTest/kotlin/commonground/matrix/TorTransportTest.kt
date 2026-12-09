package commonground.matrix

import de.connect2x.trixnity.clientserverapi.client.MatrixClientServerApiClientImpl
import io.ktor.http.Url
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import java.io.DataInputStream
import java.net.InetAddress
import java.net.ServerSocket
import java.net.SocketTimeoutException
import java.util.concurrent.FutureTask
import java.util.concurrent.TimeUnit
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertTrue

class TorTransportTest {
    private fun listener() = ServerSocket(0, 16, InetAddress.getByName("127.0.0.1")).apply {
        soTimeout = 1500
    }

    private suspend fun rejected(baseUrl: String, proxyPort: Int) {
        val engine = torMatrixEngine(proxyPort)
        val client = MatrixClientServerApiClientImpl(baseUrl = Url(baseUrl), httpClientEngine = engine)
        try {
            assertTrue(withTimeout(10_000) { client.server.getVersions() }.isFailure)
        } finally {
            client.close()
            engine.close()
        }
    }

    @Test fun unavailableProxyNeverConnectsDirectly() = runBlocking<Unit> {
        listener().use { target ->
            val unavailable = listener().use { it.localPort }
            rejected("http://127.0.0.1:${target.localPort}", unavailable)
            assertFailsWith<SocketTimeoutException> { target.accept().close() }
        }
    }

    @Test fun hostnameSentToSocksAndRejectionPropagates() = runBlocking<Unit> {
        listener().use { proxy ->
            proxy.soTimeout = 5000
            val request = FutureTask {
                proxy.accept().use { socket ->
                    socket.soTimeout = 3000
                    val input = DataInputStream(socket.getInputStream())
                    val output = socket.getOutputStream()
                    assertEquals(5, input.readUnsignedByte())
                    val methods = ByteArray(input.readUnsignedByte())
                    input.readFully(methods)
                    assertTrue(methods.contains(0.toByte()))
                    output.write(byteArrayOf(5, 0))
                    output.flush()
                    assertEquals(5, input.readUnsignedByte())
                    assertEquals(1, input.readUnsignedByte())
                    assertEquals(0, input.readUnsignedByte())
                    assertEquals(3, input.readUnsignedByte()) // SOCKS hostname, not local DNS lookup
                    val name = ByteArray(input.readUnsignedByte())
                    input.readFully(name)
                    assertEquals("matrix.invalid", name.toString(Charsets.US_ASCII))
                    assertEquals(443, input.readUnsignedShort())
                    output.write(byteArrayOf(5, 4, 0, 1, 0, 0, 0, 0, 0, 0))
                    output.flush()
                }
            }
            Thread(request, "fixture-socks").apply { isDaemon = true; start() }
            rejected("https://matrix.invalid", proxy.localPort)
            request.get(10, TimeUnit.SECONDS)
        }
    }
}
