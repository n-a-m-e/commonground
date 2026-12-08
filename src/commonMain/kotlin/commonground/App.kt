package commonground

import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import commonground.catalogue.CatalogueSnapshot
import commonground.preview.DemonstrationCatalogue
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.serialization.json.Json
import kotlinx.serialization.decodeFromString

sealed interface AppState {
    data object Loading : AppState
    data object Error : AppState
    data class Ready(val snapshot: CatalogueSnapshot) : AppState
}

/** Shared state holder; the composition owns the cancellable loading operation. */
class CatalogueViewModel(private val loadText: suspend () -> String) {
    private val mutableState = MutableStateFlow<AppState>(AppState.Loading)
    val state: StateFlow<AppState> = mutableState.asStateFlow()

    suspend fun load() {
        mutableState.value = AppState.Loading
        try {
            val body = loadText()
            require(body.isNotBlank())
            val snapshot = Json { ignoreUnknownKeys = true }.decodeFromString<CatalogueSnapshot>(body)
            require(snapshot.schemaVersion == 1 && snapshot.features.isNotEmpty())
            mutableState.value = AppState.Ready(snapshot)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            mutableState.value = AppState.Error
        }
    }
}

/** Platform-independent entry point; hosts supply only transport and optional readiness reporting. */
@Composable
fun App(loadText: suspend () -> String, onReady: () -> Unit = {}) {
    val currentLoader by rememberUpdatedState(loadText)
    val model = remember { CatalogueViewModel { currentLoader() } }
    val state by model.state.collectAsState()
    var retry by remember { mutableIntStateOf(0) }
    LaunchedEffect(model, retry) { model.load() }
    App(state, onRetry = { retry++ })
    if (state is AppState.Ready) {
        SideEffect { onReady() }
    }
}

/** Same rendering entry used by hosts, previews and tests; no platform API. */
@Composable
fun App(state: AppState, onRetry: () -> Unit = {}) {
    when (state) {
        is AppState.Ready -> DemonstrationCatalogue(state.snapshot)
        AppState.Loading, AppState.Error -> MaterialTheme {
            Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                Column(horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    if (state == AppState.Error) {
                        Text("Unable to load the public catalogue.")
                        Button(onClick = onRetry) { Text("Retry") }
                    } else {
                        CircularProgressIndicator()
                        Text("Loading public catalogue…")
                    }
                }
            }
        }
    }
}
