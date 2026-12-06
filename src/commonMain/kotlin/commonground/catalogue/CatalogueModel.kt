package commonground.catalogue

/** Public, versioned snapshot; independent of Sphinx's internal schema. */
data class CatalogueSnapshot(
    val schemaVersion: Int,
    val sourceRevision: String,
    val records: List<CatalogueRecord>,
) {
    val byId: Map<String, CatalogueRecord> = records.associateBy { it.id }
    val features: List<CatalogueRecord> = records.filter { it.kind == "feature" }.sortedBy { it.title }
    val goals: List<CatalogueRecord> = records.filter { it.kind == "goal" }.sortedBy { it.title }
}

data class CatalogueRecord(
    val id: String,
    val kind: String,
    val title: String,
    val summary: String,
    val approach: String,
    val beneficiary: String,
    val status: String,
    val delivery: String,
    val reviewState: String,
    val reviewedOn: String,
    val sourceUrl: String,
    val tracking: String,
    val goals: List<String>,
    val uses: List<String>,
    val dependsOn: List<String>,
    val comparedWith: List<String>,
    val requires: List<String>,
    val belongsTo: List<String>,
    val affects: List<String>,
    val verifies: List<String>,
    val supersedes: List<String>,
)

fun CatalogueSnapshot.filteredFeatures(
    query: String = "",
    goal: String? = null,
    beneficiary: String? = null,
    decision: String? = null,
    delivery: String? = null,
): List<CatalogueRecord> {
    val terms = query.trim().split(Regex("\\s+")).filter { it.isNotEmpty() }
    return features.filter { feature ->
        val searchable = listOf(feature.id, feature.title, feature.summary, feature.approach,
            feature.beneficiary, feature.status, feature.delivery, feature.tracking) +
            (feature.goals + feature.uses + feature.comparedWith).mapNotNull { byId[it]?.title }
        (goal == null || goal in feature.goals) &&
            (beneficiary == null || feature.beneficiary == beneficiary) &&
            (decision == null || feature.status == decision) &&
            (delivery == null || feature.delivery == delivery) &&
            terms.all { term -> searchable.any { it.contains(term, ignoreCase = true) } }
    }
}
