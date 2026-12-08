package commonground

import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.Alignment
import androidx.compose.ui.unit.dp
import commonground.catalogue.CatalogueSnapshot
import commonground.preview.DemonstrationCatalogue
import kotlinx.coroutines.CancellationException

/** Platform supplies loading and readiness; no DI framework or browser APIs in shared UI. */
@Composable
fun CatalogueApp(loadCatalogue: suspend () -> CatalogueSnapshot, onReady: () -> Unit = {}) {
    var snapshot by remember { mutableStateOf<CatalogueSnapshot?>(null) }
    var error by remember { mutableStateOf(false) }
    var retry by remember { mutableIntStateOf(0) }
    LaunchedEffect(retry) {
        error = false
        try {
            val loaded = loadCatalogue()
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
        SideEffect { onReady() }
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
