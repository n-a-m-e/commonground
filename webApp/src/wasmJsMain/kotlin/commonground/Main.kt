package commonground

import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.window.ComposeViewport
import kotlinx.coroutines.await
import kotlin.js.JsAny
import kotlin.js.JsString
import kotlin.js.Promise
import kotlin.js.js

// Relative URL preserves GitHub Pages repository subpaths.
private fun fetchCatalogue(url: String): Promise<JsAny?> =
    js("fetch(url).then(r => r.ok ? r.text() : '').catch(() => '')")

private fun markCatalogueReady(): Unit =
    js("document.documentElement.dataset.catalogueReady = 'true'")

@OptIn(ExperimentalComposeUiApi::class)
fun main() {
    ComposeViewport {
        App(
            loadText = { fetchCatalogue("./features/catalogue.json").await<JsString>().toString() },
            onReady = ::markCatalogueReady,
        )
    }
}
