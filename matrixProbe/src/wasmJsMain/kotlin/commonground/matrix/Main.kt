package commonground.matrix

import kotlin.js.js
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.launch

private fun mark(value: String): Unit = js("document.documentElement.dataset.matrixProbe = value")

fun main() {
    MainScope().launch {
        try {
            MatrixProbe.versions()
            MatrixProbe.serverError()
            mark("pass")
        } catch (error: Throwable) {
            mark("fail")
            throw error
        }
    }
}
