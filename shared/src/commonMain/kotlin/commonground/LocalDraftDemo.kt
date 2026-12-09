package commonground

import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import commonground.data.LocalNoteRepository
import kotlinx.coroutines.launch

/** A real SQLDelight read/write path using fictional data only. */
@Composable
fun LocalDraftDemo(notes: LocalNoteRepository, onReady: () -> Unit = {}) {
    val scope = rememberCoroutineScope()
    var bodies by remember(notes) { mutableStateOf<List<String>>(emptyList()) }
    var busy by remember(notes) { mutableStateOf(true) }
    LaunchedEffect(notes) {
        notes.insert(1, "Fictional draft")
        bodies = notes.list().map { it.body }
        check(bodies == listOf("Fictional draft"))
        busy = false
        onReady()
    }
    MaterialTheme {
        Column(Modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text("Local structured data", style = MaterialTheme.typography.headlineSmall)
            Text("Fictional SQLDelight demonstration. Data resets when this page closes.")
            bodies.forEach { Text(it) }
            Button(enabled = !busy && bodies.isNotEmpty(), onClick = {
                busy = true
                scope.launch {
                    try {
                        notes.delete(1)
                        bodies = notes.list().map { it.body }
                    } finally { busy = false }
                }
            }) { Text("Delete fictional draft") }
            Button(enabled = !busy && bodies.isEmpty(), onClick = {
                busy = true
                scope.launch {
                    try {
                        notes.insert(1, "Fictional draft")
                        bodies = notes.list().map { it.body }
                    } finally { busy = false }
                }
            }) { Text("Restore fictional draft") }
        }
    }
}
