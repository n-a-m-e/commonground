package commonground.preview

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp

// Technical smoke test only; not an approved product screen.
@Composable
fun PreviewStatus(ready: Boolean, onToggle: () -> Unit, modifier: Modifier = Modifier) {
    Column(modifier.padding(24.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text("CommonGround", style = MaterialTheme.typography.headlineSmall)
        Text("Fictional preview · no real account")
        Text(if (ready) "Interaction verified locally" else "Ready to test interaction")
        Button(onClick = onToggle) { Text(if (ready) "Reset" else "Test interaction") }
    }
}

@Preview(name = "Cloud build smoke test", group = "Foundation", widthDp = 360, heightDp = 640)
@Composable
fun FoundationScreenPreview() {
    val ready = remember { mutableStateOf(false) }
    MaterialTheme(colorScheme = if (isSystemInDarkTheme()) darkColorScheme() else lightColorScheme()) {
        Surface(Modifier.fillMaxSize()) {
            PreviewStatus(ready.value, { ready.value = !ready.value })
        }
    }
}
