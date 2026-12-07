package commonground

import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.Modifier
import androidx.compose.ui.Alignment
import androidx.compose.ui.window.ComposeViewport
import androidx.compose.ui.unit.dp
import commonground.catalogue.CatalogueSnapshot
import commonground.preview.DemonstrationCatalogue
import kotlinx.coroutines.await
import kotlinx.coroutines.CancellationException
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.json.Json
import kotlin.js.JsAny
import kotlin.js.JsString
import kotlin.js.Promise
import kotlin.js.js

// Same-origin relative URL works under GitHub Pages' repository subpath.
// Use the browser's native fetch without another HTTP client dependency.
private fun fetchCatalogue(url: String): Promise<JsAny?> =
    js("fetch(url).then(r => r.ok ? r.text() : '').catch(() => '')")

private fun markCatalogueReady(): Unit =
    js("document.documentElement.dataset.catalogueReady = 'true'")

@OptIn(ExperimentalComposeUiApi::class)
fun main() {
    ComposeViewport {
        var snapshot by remember { mutableStateOf<CatalogueSnapshot?>(null) }
        var error by remember { mutableStateOf(false) }
        var retry by remember { mutableIntStateOf(0) }
        LaunchedEffect(retry) {
            error = false
            try {
                val body = fetchCatalogue("./features/catalogue.json").await<JsString>().toString()
                require(body.isNotBlank())
                val loaded = Json { ignoreUnknownKeys = true }.decodeFromString<CatalogueSnapshot>(body)
                require(loaded.schemaVersion == 1 && loaded.features.isNotEmpty())
                snapshot = loaded
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                error = true
            }
        }
        val loaded = snapshot
        if (loaded != null) {
            DemonstrationCatalogue(loaded)
            SideEffect { markCatalogueReady() }
        } else {
            MaterialTheme {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(12.dp)) {
                        if (error) {
                            Text("Unable to load the public catalogue.")
                            Button(onClick = { retry++ }) { Text("Retry") }
                        } else {
                            CircularProgressIndicator()
                            Text("Loading public catalogue…")
                        }
                    }
                }
            }
        }
    }
}
