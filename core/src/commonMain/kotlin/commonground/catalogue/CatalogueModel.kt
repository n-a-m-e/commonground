package commonground.catalogue

import kotlinx.serialization.Serializable
import kotlinx.serialization.SerialName
import kotlinx.serialization.Transient

/** Public, versioned snapshot; independent of Sphinx's internal schema. */
@Serializable
data class CatalogueSnapshot(
    @SerialName("schema_version") val schemaVersion: Int,
    @SerialName("source_revision") val sourceRevision: String,
    val records: List<CatalogueRecord>,
) {
    @Transient val byId: Map<String, CatalogueRecord> = records.associateBy { it.id }
    @Transient val features: List<CatalogueRecord> = records.filter { it.kind == "feature" }.sortedBy { it.title }
    @Transient val goals: List<CatalogueRecord> = records.filter { it.kind == "goal" }.sortedBy { it.title }
}

@Serializable
data class CatalogueRecord(
    val id: String,
    @SerialName("type") val kind: String,
    val title: String,
    val summary: String,
    val approach: String,
    val beneficiary: String,
    val status: String,
    val delivery: String,
    @SerialName("review_state") val reviewState: String,
    @SerialName("reviewed_on") val reviewedOn: String,
    @SerialName("source_url") val sourceUrl: String,
    val tracking: String,
    val goals: List<String>,
    val uses: List<String>,
    @SerialName("depends_on") val dependsOn: List<String>,
    @SerialName("compared_with") val comparedWith: List<String>,
    val requires: List<String>,
    @SerialName("belongs_to") val belongsTo: List<String>,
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
