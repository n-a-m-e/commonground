package commonground.matrix

import kotlin.js.js
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.launch

private fun mark(value: String): Unit = js("document.documentElement.dataset.matrixProbe = value")

fun main() {
    MainScope().launch {
        try {
            println("Matrix phase: versions")
            MatrixProbe.versions()
            println("Matrix phase: server error")
            MatrixProbe.serverError()
            println("Matrix phase: upstream IndexedDB repository")
            verifyMatrixPersistence()
            mark("pass")
        } catch (error: Throwable) {
            var cause: Throwable? = error
            repeat(10) {
                val current = cause ?: return@repeat
                println(current.stackTraceToString())
                cause = current.cause
            }
            mark("fail")
            throw error
        }
    }
}
