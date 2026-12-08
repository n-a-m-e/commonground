package commonground.server

import io.ktor.client.request.get
import io.ktor.client.statement.bodyAsText
import io.ktor.http.HttpStatusCode
import io.ktor.server.testing.testApplication
import kotlin.test.Test
import kotlin.test.assertEquals

class ServerTest {
    @Test fun healthAndReadiness() = testApplication {
        application { serverModule { true } }
        assertEquals("ok", client.get("/health").bodyAsText())
        assertEquals("ready", client.get("/ready").bodyAsText())
        assertEquals(HttpStatusCode.NotFound, client.get("/_matrix/client/versions").status)
        assertEquals(HttpStatusCode.NotFound, client.get("/entities").status)
    }

    @Test fun dependencyFailure() = testApplication {
        application { serverModule { false } }
        assertEquals(HttpStatusCode.OK, client.get("/health").status)
        assertEquals(HttpStatusCode.ServiceUnavailable, client.get("/ready").status)
    }
}
