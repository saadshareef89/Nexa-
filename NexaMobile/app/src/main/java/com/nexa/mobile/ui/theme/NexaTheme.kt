package com.nexa.mobile.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

object NexaColors {
    val BgDark = Color(0xFF0A0E17)
    val SurfaceDark = Color(0xFF111827)
    val SurfaceCard = Color(0xFF1A2333)
    val BorderSubtle = Color(0xFF283548)
    val CyanPrimary = Color(0xFF00E5FF)
    val VioletAccent = Color(0xFF8B5CF6)
    val EmeraldOk = Color(0xFF10B981)
    val AmberWarn = Color(0xFFF59E0B)
    val RedError = Color(0xFFEF4444)
    val TextPrimary = Color(0xFFF3F4F6)
    val TextSecondary = Color(0xFF9CA3AF)
}

private val NexaDarkColorScheme = darkColorScheme(
    primary = NexaColors.CyanPrimary,
    secondary = NexaColors.VioletAccent,
    background = NexaColors.BgDark,
    surface = NexaColors.SurfaceDark,
    surfaceVariant = NexaColors.SurfaceCard,
    onPrimary = Color(0xFF04131A),
    onSecondary = Color.White,
    onBackground = NexaColors.TextPrimary,
    onSurface = NexaColors.TextPrimary,
    onSurfaceVariant = NexaColors.TextSecondary,
    error = NexaColors.RedError
)

@Composable
fun NexaTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = NexaDarkColorScheme,
        content = content
    )
}
