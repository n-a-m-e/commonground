package commonground

import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.window.ComposeViewport
import commonground.catalogue.CatalogueSnapshot
import kotlinx.coroutines.await
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.json.Json
import kotlin.js.JsAny
import kotlin.js.JsString
import kotlin.js.Promise
import kotlin.js.js

// Same-origin relative URL also works below the GitHub Pages repository path.
private fun fetchCatalogue(url: String): Promise<JsAny?> =
    js("fetch(url).then(r => r.ok ? r.text() : '').catch(() => '')")

private fun markCatalogueReady(): Unit =
    js("document.documentElement.dataset.catalogueReady = 'true'")

private suspend fun loadCatalogue(): CatalogueSnapshot {
    val body = fetchCatalogue("./features/catalogue.json").await<JsString>().toString()
    require(body.isNotBlank())
    return Json { ignoreUnknownKeys = true }.decodeFromString<CatalogueSnapshot>(body)
}

@OptIn(ExperimentalComposeUiApi::class)
fun main() = ComposeViewport {
    CatalogueApp(::loadCatalogue, ::markCatalogueReady)
}
