package commonground.preview

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import commonground.theme.CommonGroundTheme
import commonground.catalogue.CatalogueSnapshot

// Standard Compose navigation for existing previews; no preview processor or new product functionality.
private class Demo(val title: String, val content: @Composable () -> Unit)
private fun demos(snapshot: CatalogueSnapshot) = listOf(
    Demo("Platform features") { PlatformFeaturesScreenPreview(snapshot) },
    Demo("Platform features · wide") { PlatformFeaturesWideScreenPreview(snapshot) },
    Demo("Settings / About") { CatalogueAboutScreenPreview(snapshot) },
    Demo("Five connected roles") { ConnectedRolesScreenPreview() },
    Demo("Organisation dashboard") { OrganisationScreenPreview() },
    Demo("Organisation dashboard · wide") { OrganisationWideScreenPreview() },
    Demo("Parent · pending") { ParentPendingScreenPreview() },
    Demo("Parent · approved") { ParentApprovedScreenPreview() },
    Demo("Parent · empty") { ParentEmptyScreenPreview() },
    Demo("Parent · declined") { ParentDeclinedScreenPreview() },
    Demo("Parent · revoked") { ParentRevokedScreenPreview() },
    Demo("Child · discover") { ChildDiscoverScreenPreview() },
    Demo("Child · pending") { ChildPendingScreenPreview() },
    Demo("Child · messaging") { ChildMessagingScreenPreview() },
    Demo("Child · revoked") { ChildRevokedScreenPreview() },
    Demo("Build smoke test") { FoundationScreenPreview() },
)

@Composable
fun DemonstrationCatalogue(snapshot: CatalogueSnapshot) = CommonGroundTheme {
    val demos = remember(snapshot) { demos(snapshot) }
    var selected by remember { mutableStateOf<Int?>(null) }
    Surface(Modifier.fillMaxSize()) {
        Column(Modifier.fillMaxSize()) {
            Row(Modifier.fillMaxWidth().padding(12.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                if (selected != null) TextButton(onClick = { selected = null }) { Text("All previews") }
                Text("CommonGround · " + (selected?.let { demos[it].title } ?: "Demonstrations"),
                    style = MaterialTheme.typography.titleLarge)
            }
            val index = selected
            if (index == null) {
                Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("Public feature catalogue and fictional screen demonstrations. No real accounts or backend.")
                    demos.forEachIndexed { i, demo ->
                        OutlinedButton(onClick = { selected = i }, modifier = Modifier.fillMaxWidth()) { Text(demo.title) }
                    }
                }
            } else {
                Box(Modifier.fillMaxWidth().weight(1f)) { key(index) { demos[index].content() } }
            }
        }
    }
}
