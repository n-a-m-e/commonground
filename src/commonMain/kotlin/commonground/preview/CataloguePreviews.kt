package commonground.preview

import androidx.compose.runtime.Composable
import androidx.compose.ui.tooling.preview.Preview
import commonground.catalogue.CatalogueAboutScreen
import commonground.catalogue.GeneratedCatalogue
import commonground.catalogue.PlatformFeaturesScreen
import commonground.theme.CommonGroundTheme

// Real public project data generated at build time; no fictional feature records.
@Preview(name = "Platform features", group = "Catalogue", widthDp = 390, heightDp = 844)
@Composable
fun PlatformFeaturesScreenPreview() = CommonGroundTheme {
    PlatformFeaturesScreen(GeneratedCatalogue.snapshot)
}

@Preview(name = "Platform features · wide", group = "Catalogue", widthDp = 900, heightDp = 760)
@Composable
fun PlatformFeaturesWideScreenPreview() = CommonGroundTheme {
    PlatformFeaturesScreen(GeneratedCatalogue.snapshot)
}

@Preview(name = "Settings / About", group = "Catalogue", widthDp = 390, heightDp = 844)
@Composable
fun CatalogueAboutScreenPreview() = CommonGroundTheme {
    CatalogueAboutScreen(GeneratedCatalogue.snapshot)
}
