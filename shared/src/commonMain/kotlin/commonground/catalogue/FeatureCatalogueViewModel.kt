package commonground.catalogue

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update

enum class CatalogueFilterField { Goal, Beneficiary, Decision, Delivery }

data class FeatureCatalogueState(
    val query: String = "",
    val goal: String? = null,
    val beneficiary: String? = null,
    val decision: String? = null,
    val delivery: String? = null,
    val expanded: Set<String> = emptySet(),
    val detailId: String? = null,
)

/** Read-only catalogue interaction state; not an authorisation mechanism. */
class FeatureCatalogueViewModel(private val snapshot: CatalogueSnapshot) {
    private val mutableState = MutableStateFlow(FeatureCatalogueState())
    val state: StateFlow<FeatureCatalogueState> = mutableState.asStateFlow()

    fun search(query: String) = mutableState.update { it.copy(query = query) }
    fun filter(field: CatalogueFilterField, value: String?) = mutableState.update {
        when (field) {
            CatalogueFilterField.Goal -> it.copy(goal = value)
            CatalogueFilterField.Beneficiary -> it.copy(beneficiary = value)
            CatalogueFilterField.Decision -> it.copy(decision = value)
            CatalogueFilterField.Delivery -> it.copy(delivery = value)
        }
    }
    fun reset() = mutableState.update { FeatureCatalogueState(detailId = it.detailId) }
    fun toggle(id: String) = mutableState.update {
        it.copy(expanded = if (id in it.expanded) it.expanded - id else it.expanded + id)
    }
    fun toggleAll(ids: Set<String>) = mutableState.update {
        it.copy(expanded = if (ids.all { id -> id in it.expanded }) emptySet() else ids)
    }
    fun showDetail(id: String?) = mutableState.update {
        it.copy(detailId = id?.takeIf(snapshot.byId::containsKey))
    }
}
