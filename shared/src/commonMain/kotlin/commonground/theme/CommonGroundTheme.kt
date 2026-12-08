package commonground.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

// Provisional palette for design exploration, not approved branding.
private val Light = lightColorScheme(
    primary = Color(0xFF32675D),
    onPrimary = Color.White,
    primaryContainer = Color(0xFFD5EDE5),
    onPrimaryContainer = Color(0xFF163D34),
    secondary = Color(0xFF506781),
    background = Color(0xFFF6F8F6),
    surface = Color(0xFFFFFFFF),
    onSurface = Color(0xFF202C28),
)
private val Dark = darkColorScheme(
    primary = Color(0xFF9ED2C1),
    onPrimary = Color(0xFF12382E),
    primaryContainer = Color(0xFF254D42),
    onPrimaryContainer = Color(0xFFD5EDE5),
    secondary = Color(0xFFB7CCE5),
    background = Color(0xFF151D1A),
    surface = Color(0xFF202B27),
    onSurface = Color(0xFFE0EBE6),
)

@Composable
fun CommonGroundTheme(content: @Composable () -> Unit) {
    MaterialTheme(colorScheme = if (isSystemInDarkTheme()) Dark else Light, content = content)
}
