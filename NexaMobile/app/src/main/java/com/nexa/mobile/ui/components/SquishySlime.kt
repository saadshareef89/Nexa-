package com.nexa.mobile.ui.components

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.Canvas
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.*
import com.nexa.mobile.model.SlimeState
import kotlinx.coroutines.delay
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.repeatOnLifecycle
import kotlin.math.*

/** Small vector character: no bitmap orb, blur, particles or continuous layout work. */
@Composable
fun SquishySlime(modifier: Modifier = Modifier, state: SlimeState = SlimeState.IDLE,
    lowPower: Boolean = true, dragging: Boolean = false, dock: Int = 0, level: Float = 0f) {
    val clock = remember { mutableFloatStateOf(0f) }
    val squash by animateFloatAsState(if (dragging) 0.78f else 1f, spring(dampingRatio = 0.38f, stiffness = 220f), label = "squash")
    val lifecycle = LocalLifecycleOwner.current.lifecycle
    LaunchedEffect(lowPower, state, lifecycle) {
      lifecycle.repeatOnLifecycle(Lifecycle.State.STARTED) {
        while (true) {
            delay(if (lowPower && state == SlimeState.IDLE) 100L else if (lowPower) 50L else 33L)
            clock.floatValue = (clock.floatValue + if (lowPower && state == SlimeState.IDLE) 0.1f else if (lowPower) 0.05f else 0.033f) % 1000f
        }
      }
    }
    Canvas(modifier) {
        val t = clock.floatValue
        val w = size.width; val h = size.height
        val cx = w * 0.5f; val cy = h * 0.52f
        val r = min(w, h) * 0.39f
        val sx = squash * if (dock != 0 && !dragging) 0.96f else 1f
        val sy = (2f - squash) * if (dock != 0 && !dragging) 1.02f else 1f
        val points = (0 until 16).map { i ->
            val a = (i * PI * 2 / 16).toFloat()
            val ripple = 1f + 0.052f * sin(t * 3.1f + i * 1.7f) + if (dragging) 0.05f * sin(t * 10 + i) else 0f
            Offset(cx + cos(a) * r * sx * ripple, cy + sin(a) * r * sy * ripple)
        }
        val path = Path()
        val first = (points.last() + points.first()) / 2f
        path.moveTo(first.x, first.y)
        points.forEachIndexed { i, p ->
            val next = (p + points[(i + 1) % points.size]) / 2f
            path.quadraticTo(p.x, p.y, next.x, next.y)
        }
        path.close()
        val colors = when (state) {
            SlimeState.LISTENING -> listOf(Color(0xFFF0FFF4), Color(0xFF9FF3D5), Color(0xFF49BBAC))
            SlimeState.THINKING -> listOf(Color(0xFFFAF1FF), Color(0xFFCFB5FF), Color(0xFF9171CE))
            SlimeState.OFFLINE -> listOf(Color(0xFFFFF8E9), Color(0xFFF2D39C), Color(0xFFCC9F70))
            else -> listOf(Color(0xFFF3FFFF), Color(0xFFA9E7F5), Color(0xFF67ADCF))
        }
        drawPath(path, Brush.linearGradient(colors, Offset(cx-r, cy-r), Offset(cx+r, cy+r)))
        drawOval(Color.White.copy(alpha = 0.5f), Offset(cx-r*0.57f,cy-r*0.68f), Size(r*0.68f,r*0.27f))
        val blink = if (t % 5.2f > 5.03f) 0.13f else 1f
        val eyeY = cy - r * 0.03f
        for (side in listOf(-1,1)) {
            val eyeX = cx + side * r * 0.34f
            drawOval(Color(0xFF183F51), Offset(eyeX-r*0.105f, eyeY-r*0.18f*blink), Size(r*0.21f,r*0.36f*blink))
            if (blink > 0.5f) drawCircle(Color.White, r*0.036f, Offset(eyeX-r*0.025f,eyeY-r*0.07f))
            drawOval(Color(0xFFF29AB7).copy(alpha = 0.65f), Offset(cx+side*r*0.57f-r*0.12f,cy+r*0.16f), Size(r*0.24f,r*0.13f))
        }
        val mouth = if (state == SlimeState.SPEAKING) if (level > 0f) 0.08f + 0.18f*abs(sin(t*16)) else 0.055f else if (state == SlimeState.LISTENING) 0.09f + 0.07f*level else 0.055f
        drawOval(Color(0xFF365465),Offset(cx-r*0.09f,cy+r*0.23f), Size(r*0.18f,r*mouth))
    }
}
