package commonground.preview

import androidx.compose.runtime.Composable
import commonground.catalogue.CatalogueAboutScreen
import commonground.catalogue.CatalogueSnapshot
import commonground.catalogue.PlatformFeaturesScreen
import commonground.theme.CommonGroundTheme

// The host supplies the real public snapshot at runtime.
@Composable
fun PlatformFeaturesScreenPreview(snapshot: CatalogueSnapshot) = CommonGroundTheme {
    PlatformFeaturesScreen(snapshot)
}

@Composable
fun PlatformFeaturesWideScreenPreview(snapshot: CatalogueSnapshot) = CommonGroundTheme {
    PlatformFeaturesScreen(snapshot)
}

@Composable
fun CatalogueAboutScreenPreview(snapshot: CatalogueSnapshot) = CommonGroundTheme {
    CatalogueAboutScreen(snapshot)
}
