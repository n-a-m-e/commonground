package commonground.matrix

import kotlin.test.Test
import kotlinx.coroutines.runBlocking

class MatrixProbeTest {
    @Test fun versionsThroughInjectedEngine() = runBlocking { MatrixProbe.versions() }
    @Test fun serverErrorIsFailure() = runBlocking { MatrixProbe.serverError() }
}
