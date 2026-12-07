package commonground

import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.window.ComposeViewport
import commonground.preview.DemonstrationCatalogue

@OptIn(ExperimentalComposeUiApi::class)
fun main() {
    ComposeViewport { DemonstrationCatalogue() }
}
