package commonground.catalogue

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.unit.dp

/** Shared, read-only settings screen. The host supplies a validated snapshot. */
@Composable
fun PlatformFeaturesScreen(
    snapshot: CatalogueSnapshot,
    modifier: Modifier = Modifier,
    onBack: (() -> Unit)? = null,
) {
    var query by remember { mutableStateOf("") }
    var goal by remember { mutableStateOf<String?>(null) }
    var beneficiary by remember { mutableStateOf<String?>(null) }
    var decision by remember { mutableStateOf<String?>(null) }
    var delivery by remember { mutableStateOf<String?>(null) }
    var expanded by remember { mutableStateOf(setOf<String>()) }
    var detailId by remember { mutableStateOf<String?>(null) }
    val results = remember(snapshot, query, goal, beneficiary, decision, delivery) {
        snapshot.filteredFeatures(query, goal, beneficiary, decision, delivery)
    }
    val uri = LocalUriHandler.current

    LazyColumn(
        modifier = modifier.fillMaxSize(),
        contentPadding = PaddingValues(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        item {
            if (onBack != null) TextButton(onClick = onBack) { Text("Back to About") }
            Text("Platform features", style = MaterialTheme.typography.headlineMedium)
            Spacer(Modifier.height(6.dp))
            Text("Explore what CommonGround aims to do, who benefits and how it could work.")
            Spacer(Modifier.height(8.dp))
            Text("Development catalogue · Agreed does not mean implemented. Seeded records and comparison references still require review.",
                style = MaterialTheme.typography.bodySmall)
        }
        item {
            OutlinedTextField(
                value = query, onValueChange = { query = it },
                label = { Text("Search features") },
                singleLine = true, modifier = Modifier.fillMaxWidth(),
            )
        }
        item {
            CatalogueFilter("Goal", goal, snapshot.goals.map { it.id to it.title }) { goal = it }
            CatalogueFilter("Benefits", beneficiary, listOf("User" to "User", "Operator" to "Platform operator", "Both" to "Both")) { beneficiary = it }
            CatalogueFilter("Decision", decision, snapshot.features.map { it.status }.distinct().sorted().map { it to it }) { decision = it }
            CatalogueFilter("Delivery", delivery, snapshot.features.map { it.delivery }.distinct().sorted().map { it to it }) { delivery = it }
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                TextButton(onClick = {
                    query = ""; goal = null; beneficiary = null; decision = null; delivery = null; expanded = emptySet()
                }) { Text("Reset filters") }
                TextButton(onClick = {
                    expanded = if (results.all { it.id in expanded }) emptySet() else results.map { it.id }.toSet()
                }, enabled = results.isNotEmpty()) { Text(if (results.isNotEmpty() && results.all { it.id in expanded }) "Collapse all" else "Expand all") }
            }
            Text("${results.size} of ${snapshot.features.size} features · ${snapshot.goals.size} goals",
                style = MaterialTheme.typography.labelLarge)
        }
        if (results.isEmpty()) item { Text("No features match these filters.") }
        items(results, key = { it.id }) { feature ->
            OutlinedCard(Modifier.fillMaxWidth()) {
                Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(feature.title, style = MaterialTheme.typography.titleMedium)
                    Text(feature.summary)
                    Text("Benefits: ${if (feature.beneficiary == "Operator") "Platform operator" else feature.beneficiary}")
                    Text("${feature.status} · ${feature.delivery}", style = MaterialTheme.typography.labelLarge)
                    TextButton(onClick = {
                        expanded = if (feature.id in expanded) expanded - feature.id else expanded + feature.id
                    }) { Text(if (feature.id in expanded) "Hide details" else "Technical details and comparisons") }
                    if (feature.id in expanded) {
                        HorizontalDivider()
                        Text("Technical approach", style = MaterialTheme.typography.titleSmall)
                        Text(feature.approach.ifBlank { "Not yet documented." })
                        RelatedRecords("Contributes to", feature.goals, snapshot) { goal = it }
                        RelatedRecords("Shared components", feature.uses, snapshot) { detailId = it }
                        RelatedRecords("Dependencies", feature.dependsOn, snapshot) { detailId = it }
                        RelatedRecords("Requirements", feature.requires, snapshot) { detailId = it }
                        if (feature.comparedWith.isNotEmpty()) {
                            Text("Comparison references", style = MaterialTheme.typography.titleSmall)
                            Text("Reference candidates only. A link does not establish equivalent functionality or superiority.",
                                style = MaterialTheme.typography.bodySmall)
                            RelatedRecords("", feature.comparedWith, snapshot) { detailId = it }
                        }
                        Text("Record: ${feature.id} · ${feature.reviewState} · ${feature.reviewedOn}",
                            style = MaterialTheme.typography.bodySmall)
                        Text("Planning references: ${feature.tracking}", style = MaterialTheme.typography.bodySmall)
                    }
                }
            }
        }
        item {
            Text("Snapshot schema ${snapshot.schemaVersion} · Catalogue input ${snapshot.sourceRevision}",
                style = MaterialTheme.typography.bodySmall)
            TextButton(onClick = { uri.openUri("https://n-a-m-e.github.io/commonground/features/") }) {
                Text("Detailed engineering documentation")
            }
        }
    }
    val detail = detailId?.let { snapshot.byId[it] }
    if (detail != null) {
        AlertDialog(
            onDismissRequest = { detailId = null },
            title = { Text(detail.title) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("${detail.kind.replaceFirstChar { it.uppercase() }} · ${detail.id}")
                    if (detail.summary.isNotBlank()) Text(detail.summary)
                    if (detail.approach.isNotBlank()) Text(detail.approach)
                    if (detail.kind == "comparison") Text("Comparison evidence is pending review; no feature equivalence is asserted.")
                    if (detail.status.isNotBlank()) Text("${detail.status} · ${detail.delivery}")
                    Text("${detail.reviewState} · ${detail.reviewedOn}", style = MaterialTheme.typography.bodySmall)
                    if (detail.sourceUrl.startsWith("https://")) {
                        TextButton(onClick = { uri.openUri(detail.sourceUrl) }) { Text("Open reference source") }
                    }
                    val related = snapshot.features.filter { feature ->
                        detail.id in feature.uses || detail.id in feature.goals ||
                            detail.id in feature.dependsOn || detail.id in feature.comparedWith ||
                            detail.id in feature.requires
                    }
                    Text("${related.size} linked features", style = MaterialTheme.typography.bodySmall)
                }
            },
            confirmButton = { TextButton(onClick = { detailId = null }) { Text("Close") } },
        )
    }
}

@Composable
private fun CatalogueFilter(
    label: String, selected: String?, options: List<Pair<String, String>>, onSelect: (String?) -> Unit,
) {
    var open by remember { mutableStateOf(false) }
    Box(Modifier.fillMaxWidth()) {
        OutlinedButton(onClick = { open = true }, modifier = Modifier.fillMaxWidth()) {
            Text("$label: ${options.firstOrNull { it.first == selected }?.second ?: "All"}")
        }
        DropdownMenu(expanded = open, onDismissRequest = { open = false }) {
            DropdownMenuItem(text = { Text("All") }, onClick = { onSelect(null); open = false })
            options.forEach { (id, title) ->
                DropdownMenuItem(text = { Text(title) }, onClick = { onSelect(id); open = false })
            }
        }
    }
}

@Composable
private fun RelatedRecords(
    title: String, ids: List<String>, snapshot: CatalogueSnapshot, onSelect: (String) -> Unit,
) {
    if (ids.isEmpty()) return
    if (title.isNotBlank()) Text(title, style = MaterialTheme.typography.titleSmall)
    ids.forEach { id ->
        TextButton(onClick = { onSelect(id) }) { Text(snapshot.byId[id]?.title ?: id) }
    }
}

/** Embeddable About entry; no account or other settings functionality. */
@Composable
fun CatalogueAboutScreen(snapshot: CatalogueSnapshot) {
    var catalogueOpen by remember { mutableStateOf(false) }
    if (catalogueOpen) {
        PlatformFeaturesScreen(snapshot, onBack = { catalogueOpen = false })
    } else {
        Column(Modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text("Settings / About", style = MaterialTheme.typography.headlineMedium)
            Text("CommonGround")
            OutlinedButton(onClick = { catalogueOpen = true }, modifier = Modifier.fillMaxWidth()) {
                Text("Platform features")
            }
            Text("Goals, capabilities, comparisons and development progress.")
        }
    }
}
