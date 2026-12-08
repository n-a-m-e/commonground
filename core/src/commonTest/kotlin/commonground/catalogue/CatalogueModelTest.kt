package commonground.catalogue

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlinx.serialization.encodeToString
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.json.Json

class CatalogueModelTest {
    private fun record(id: String, kind: String, title: String, goals: List<String> = emptyList(),
        beneficiary: String = "user", status: String = "agreed", delivery: String = "planned") = CatalogueRecord(
        id, kind, title, "summary", "approach", beneficiary, status, delivery, "reviewed", "2026-12-09",
        "https://example.test", "COM-test", goals, emptyList(), emptyList(), emptyList(), emptyList(),
        emptyList(), emptyList(), emptyList(), emptyList())

    private val privacy = record("G1", "goal", "Private communication")
    private val a = record("F1", "feature", "Alpha", listOf("G1"))
    private val b = record("F2", "feature", "Beta", beneficiary = "operator", status = "proposed")
    private val snapshot = CatalogueSnapshot(1, "test", listOf(b, privacy, a))

    @Test fun indexesSortAndSeparateRecordTypes() {
        assertEquals(listOf("F1", "F2"), snapshot.features.map { it.id })
        assertEquals(listOf(privacy), snapshot.goals)
        assertEquals(a, snapshot.byId["F1"])
    }
    @Test fun searchUsesRelatedTitlesAndAllTermsIgnoringCase() {
        assertEquals(listOf(a), snapshot.filteredFeatures("  ALPHA private  "))
        assertEquals(emptyList(), snapshot.filteredFeatures("alpha absent"))
        assertEquals(listOf(a, b), snapshot.filteredFeatures("   "))
    }
    @Test fun independentFiltersComposeWithoutBroadening() {
        assertEquals(listOf(a), snapshot.filteredFeatures(goal = "G1", beneficiary = "user", decision = "agreed", delivery = "planned"))
        assertEquals(emptyList(), snapshot.filteredFeatures(goal = "G1", beneficiary = "operator"))
        assertEquals(listOf(b), snapshot.filteredFeatures(decision = "proposed"))
    }
    @Test fun serializationRecreatesDerivedIndexes() {
        val loaded = Json.decodeFromString<CatalogueSnapshot>(Json.encodeToString(snapshot))
        assertEquals(snapshot, loaded)
        assertEquals(snapshot.byId, loaded.byId)
        assertEquals(listOf(a), loaded.filteredFeatures("private"))
    }
}
