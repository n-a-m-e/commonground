# Synthetic Ktor extension of the pinned JVM fixture, not CommonGround product code.
# Retain the existing Nixpkgs builder, lock format, tasks and output checks.
{ reference }:
reference.overrideAttrs (finalAttrs: previousAttrs: {
  pname = "commonground-kotlin-ktor-reference";
  postPatch = (previousAttrs.postPatch or "") + ''
    cat >> app/build.gradle.kts <<'GRADLE'

    dependencies {
        implementation("io.ktor:ktor-server-core:3.3.1")
        implementation("io.ktor:ktor-server-netty:3.3.1")
        testImplementation("io.ktor:ktor-server-test-host:3.3.1")
    }
    GRADLE

    cat > app/src/main/kotlin/example/app/Main.kt <<'KOTLIN'
    package example.app

    import example.core.greeting
    import example.shared.exclaim
    import io.ktor.server.application.Application
    import io.ktor.server.engine.embeddedServer
    import io.ktor.server.netty.Netty
    import io.ktor.server.response.respondText
    import io.ktor.server.routing.get
    import io.ktor.server.routing.routing

    fun Application.referenceModule() {
        routing {
            get("/health") {
                call.respondText(exclaim(greeting("nix")))
            }
        }
    }

    fun main(args: Array<String>) {
        if (args.firstOrNull() == "--serve") {
            embeddedServer(Netty, host = "127.0.0.1", port = 8080,
                module = Application::referenceModule).start(wait = true)
        } else {
            println(exclaim(greeting("nix")))
        }
    }
    KOTLIN

    mkdir -p app/src/test/kotlin/example/app
    cat > app/src/test/kotlin/example/app/KtorReferenceTest.kt <<'KOTLIN'
    package example.app

    import io.ktor.client.request.get
    import io.ktor.client.statement.bodyAsText
    import io.ktor.http.HttpStatusCode
    import io.ktor.server.application.Application
    import io.ktor.server.engine.embeddedServer
    import io.ktor.server.netty.Netty
    import io.ktor.server.testing.testApplication
    import java.net.URI
    import java.net.http.HttpClient
    import java.net.http.HttpRequest
    import java.net.http.HttpResponse
    import java.time.Duration
    import kotlinx.coroutines.runBlocking
    import kotlin.test.Test
    import kotlin.test.assertEquals

    class KtorReferenceTest {
        @Test
        fun healthRoute() = testApplication {
            application { referenceModule() }
            val response = client.get("/health")
            assertEquals(HttpStatusCode.OK, response.status)
            assertEquals("Hello, Nix!", response.bodyAsText())
        }

        @Test
        fun missingRoute() = testApplication {
            application { referenceModule() }
            assertEquals(HttpStatusCode.NotFound, client.get("/not-found").status)
        }

        @Test
        fun realLoopbackServer() {
            val server = embeddedServer(Netty, host = "127.0.0.1", port = 0,
                module = Application::referenceModule)
            try {
                server.start(wait = false)
                val port = runBlocking { server.engine.resolvedConnectors() }.single().port
                val client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(10)).build()
                val request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:$port/health"))
                    .timeout(Duration.ofSeconds(10)).build()
                val response = client.send(request, HttpResponse.BodyHandlers.ofString())
                assertEquals(200, response.statusCode())
                assertEquals("Hello, Nix!", response.body())
            } finally {
                server.stop(0, 1000)
            }
        }
    }
    KOTLIN
  '';
  postCheck = (previousAttrs.postCheck or "") + ''
    # Ensure the new tests actually executed. XML includes nondeterministic
    # timing/host information, so do not add it to reproducible artifacts.
    python3 - <<'PY'
    from pathlib import Path
    import xml.etree.ElementTree as ET
    files = list(Path("app/build/test-results/test").glob("TEST-example.app.KtorReferenceTest.xml"))
    assert len(files) == 1, "Ktor test evidence missing"
    suite = ET.parse(files[0]).getroot()
    assert int(suite.attrib["tests"]) == 3, suite.attrib
    assert all(int(suite.attrib.get(k, "0")) == 0 for k in ("failures", "errors", "skipped")), suite.attrib
    print("Ktor reference: 3 executed tests, 0 failures/errors/skips")
    PY
  '';
  postInstall = (previousAttrs.postInstall or "") + ''
    test -f "$out/application/lib/ktor-server-netty-jvm-3.3.1.jar"
    test -f "$out/application/lib/ktor-server-core-jvm-3.3.1.jar"
  '';
})
