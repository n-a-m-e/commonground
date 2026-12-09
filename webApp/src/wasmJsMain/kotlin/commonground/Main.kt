package commonground

import androidx.compose.runtime.*
import androidx.compose.ui.ExperimentalComposeUiApi
import commonground.data.openBrowserLocalNotes
import androidx.compose.ui.window.ComposeViewport
import kotlinx.coroutines.await
import kotlin.js.JsAny
import kotlin.js.JsString
import kotlin.js.Promise
import kotlin.js.js

// Relative URL preserves GitHub Pages repository subpaths.
private fun fetchCatalogue(url: String): Promise<JsAny?> =
    js("fetch(url).then(r => r.ok ? r.text() : '').catch(() => '')")

private fun localDataRequested(): Boolean = js("location.hash === '#local-data'")
private fun markLocalDataReady(): Unit = js("document.documentElement.dataset.localDataReady = 'true'")

private fun markCatalogueReady(): Unit =
    js("document.documentElement.dataset.catalogueReady = 'true'")

@OptIn(ExperimentalComposeUiApi::class)
fun main() {
    ComposeViewport {
        if (localDataRequested()) {
            val session by produceState<commonground.data.BrowserLocalNotes?>(null) {
                val opened = openBrowserLocalNotes()
                try {
                    value = opened
                    kotlinx.coroutines.awaitCancellation()
                } finally {
                    opened.close()
                }
            }
            session?.let { LocalDraftDemo(it.notes, ::markLocalDataReady) }
        } else {
            App(
                loadText = { fetchCatalogue("./features/catalogue.json").await<JsString>().toString() },
                onReady = ::markCatalogueReady,
            )
        }
    }
}
