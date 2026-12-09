package commonground.matrix

import io.github.androidpoet.tor.Isolation
import io.github.androidpoet.tor.Tor
import io.github.androidpoet.tor.TorConfig
import io.ktor.http.Url
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import java.net.InetAddress
import java.net.ServerSocket
import java.net.SocketTimeoutException
import java.nio.file.Files
import kotlin.test.Test
import kotlin.test.assertFailsWith
import kotlin.test.assertTrue
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals

class UpstreamTorEngineTest {
    @Test fun upstreamLoaderUsesRebuiltNativeLibrary() {
        // Use the SDK's existing resource-loading path. Verify the actual bytes
        // it will read before calling its real JNI bridge, without bootstrapping.
        val expected = Files.readAllBytes(java.nio.file.Path.of(
            checkNotNull(System.getenv("CG_TOR_NATIVE_LIBRARY"))
        ))
        val bridge = Class.forName("io.github.androidpoet.tor.internal.TorBridge", false, Tor::class.java.classLoader)
        val resource = checkNotNull(bridge.getResourceAsStream("/tor-kmp/native/linux-x86-64/libtorkmp.so"))
        assertContentEquals(expected, resource.use { it.readBytes() })
        val bytes = bridge.getMethod("randomBytes", Integer.TYPE).invoke(null, 32) as ByteArray
        assertEquals(32, bytes.size)
    }

    @Test fun closedTorNeverFallsBack() = runBlocking<Unit> {
        val directory = Files.createTempDirectory("cg-upstream-tor")
        try {
            ServerSocket(0, 16, InetAddress.getByName("127.0.0.1")).use { target ->
                target.soTimeout = 1500
                val torClient = Tor(TorConfig(dataDirectory = directory.toString()))
                torClient.close()
                try {
                    // Exercise the same native entry point intended for application use.
                    for (host in listOf("127.0.0.1", "localhost")) {
                        withNativeMatrix(torClient, Isolation("fictional-matrix-account"),
                            Url("http://$host:${target.localPort}")) { client, _ ->
                            assertTrue(withTimeout(10_000) { client.server.getVersions() }.isFailure)
                            assertFailsWith<SocketTimeoutException> { target.accept().close() }
                        }
                    }
                } finally {
                    torClient.close()
                }
            }
        } finally {
            directory.toFile().deleteRecursively()
        }
    }
}
