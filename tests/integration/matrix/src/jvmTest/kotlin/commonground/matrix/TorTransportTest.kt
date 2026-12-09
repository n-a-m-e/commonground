package commonground.matrix

import io.ktor.http.Url
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import java.io.DataInputStream
import java.net.InetAddress
import java.net.ServerSocket
import java.net.SocketTimeoutException
import java.net.Socket
import java.nio.file.Files
import kotlinx.coroutines.delay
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
        withTorMatrixClient(Url(baseUrl), proxyPort) { client ->
            assertTrue(withTimeout(10_000) { client.server.getVersions() }.isFailure)
        }
    }

    @Test fun unavailableProxyNeverConnectsDirectly() = runBlocking<Unit> {
        listener().use { target ->
            val unavailable = listener().use { it.localPort }
            rejected("http://127.0.0.1:${target.localPort}", unavailable)
            assertFailsWith<SocketTimeoutException> { target.accept().close() }
        }
    }

    private fun readSocksConnect(socket: Socket, host: String, port: Int) {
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
        assertEquals(3, input.readUnsignedByte())
        val name = ByteArray(input.readUnsignedByte())
        input.readFully(name)
        assertEquals(host, name.toString(Charsets.US_ASCII))
        assertEquals(port, input.readUnsignedShort())
    }

    @Test fun hostnameSentToSocksAndRejectionPropagates() = runBlocking<Unit> {
        listener().use { proxy ->
            proxy.soTimeout = 5000
            val request = FutureTask {
                proxy.accept().use { socket ->
                    socket.soTimeout = 3000
                    readSocksConnect(socket, "matrix.invalid", 443)
                    val output = socket.getOutputStream()
                    output.write(byteArrayOf(5, 4, 0, 1, 0, 0, 0, 0, 0, 0))
                    output.flush()
                }
            }
            Thread(request, "fixture-socks").apply { isDaemon = true; start() }
            rejected("https://matrix.invalid", proxy.localPort)
            request.get(10, TimeUnit.SECONDS)
        }
    }

    @Test fun matrixResponseTravelsThroughSocksFixture() = runBlocking<Unit> {
        listener().use { proxy ->
            proxy.soTimeout = 5000
            val request = FutureTask {
                proxy.accept().use { socket ->
                    socket.soTimeout = 3000
                    readSocksConnect(socket, "matrix.invalid", 80)
                    val output = socket.getOutputStream()
                    output.write(byteArrayOf(5, 0, 0, 1, 127, 0, 0, 1, 0, 0))
                    output.flush()
                    val reader = socket.getInputStream().bufferedReader(Charsets.US_ASCII)
                    assertEquals("GET /_matrix/client/versions HTTP/1.1", reader.readLine())
                    var hostSeen = false
                    while (true) {
                        val line = reader.readLine() ?: error("Incomplete HTTP request")
                        if (line.isEmpty()) break
                        if (line.equals("Host: matrix.invalid", ignoreCase = true)) hostSeen = true
                    }
                    assertTrue(hostSeen)
                    val body = """{"versions":["v1.11"],"unstable_features":{}}"""
                    val reply = "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: ${body.toByteArray(Charsets.UTF_8).size}\r\nConnection: close\r\n\r\n$body"
                    output.write(reply.toByteArray(Charsets.UTF_8))
                    output.flush()
                }
            }
            Thread(request, "fixture-socks-success").apply { isDaemon = true; start() }
            withTorMatrixClient(Url("http://matrix.invalid"), proxy.localPort) { client ->
                assertEquals(listOf("v1.11"), withTimeout(10_000) { client.server.getVersions().getOrThrow() }.versions)
            }
            request.get(10, TimeUnit.SECONDS)
        }
    }

    @Test fun realTorWithDisabledNetworkNeverFallsBack() = runBlocking<Unit> {
        val directory = Files.createTempDirectory("cg-tor-disabled")
        val log = directory.resolve("tor.log").toFile()
        try {
            listener().use { target ->
                val port = listener().use { it.localPort }
                // The pinned Nix Tor executable is a required candidate build input.
                // DisableNetwork prevents real external traffic from this test.
                val process = ProcessBuilder(
                    "tor", "--RunAsDaemon", "0", "--DisableNetwork", "1",
                    "--DataDirectory", directory.resolve("state").toString(),
                    "--SocksPort", "127.0.0.1:$port", "--Log", "notice stdout",
                ).redirectErrorStream(true).redirectOutput(log).start()
                try {
                    withTimeout(10_000) {
                        while (!log.readText().contains("DisableNetwork is set")) {
                            check(process.isAlive) { log.readText() }
                            delay(100)
                        }
                    }
                    assertTrue(process.isAlive, log.readText())
                    rejected("http://127.0.0.1:${target.localPort}", port)
                    assertFailsWith<SocketTimeoutException> { target.accept().close() }
                } finally {
                    process.destroy()
                    if (!process.waitFor(5, TimeUnit.SECONDS)) {
                        process.destroyForcibly()
                        check(process.waitFor(5, TimeUnit.SECONDS))
                    }
                }
                rejected("http://127.0.0.1:${target.localPort}", port)
                assertFailsWith<SocketTimeoutException> { target.accept().close() }
            }
        } finally {
            directory.toFile().deleteRecursively()
        }
    }
}
