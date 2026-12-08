package example.shared

import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.ImageComposeScene
import androidx.compose.ui.unit.Density
import java.io.ByteArrayInputStream
import java.io.File
import javax.imageio.ImageIO
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertTrue

@OptIn(ExperimentalComposeUiApi::class)
class ComposeRenderTest {
    private fun verify(density: Int) {
        val width = 320 * density
        val height = 180 * density
        val scene = ImageComposeScene(width = width, height = height, density = Density(density.toFloat(), 1f)) {
            ReferenceCard()
        }
        try {
            scene.render(0).close()
            val image = scene.render(600_000_000L)
            val bytes = try {
                assertNotNull(image.encodeToData()).use { it.bytes }
            } finally {
                image.close()
            }
            val pixels = assertNotNull(ImageIO.read(ByteArrayInputStream(bytes)))
            assertEquals(width, pixels.width)
            assertEquals(height, pixels.height)
            assertEquals(0xff205080.toInt(), pixels.getRGB(5 * density, 5 * density))
            assertEquals(0xfffafafa.toInt(), pixels.getRGB(width - 5, height - 5))
            // Check that text actually produced dark ink below the coloured band.
            val ink = (40 * density until 100 * density).sumOf { y ->
                (8 * density until 250 * density).count { x ->
                    val c = pixels.getRGB(x, y)
                    ((c shr 16) and 255) < 100 &&
                        ((c shr 8) and 255) < 100 && (c and 255) < 100
                }
            }
            assertTrue(ink > 40 * density * density, "Expected rendered text")
            File("build/reference-renders").apply { mkdirs() }
                .resolve("density-$density.png").writeBytes(bytes)
        } finally {
            scene.close()
        }
    }

    @Test fun densityOne() = verify(1)
    @Test fun densityTwo() = verify(2)
}
