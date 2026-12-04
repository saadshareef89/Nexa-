package com.nexa.mobile.service

import android.app.*
import android.content.*
import android.content.pm.ServiceInfo
import android.content.res.Configuration
import android.graphics.PixelFormat
import android.graphics.Rect
import android.os.*
import android.provider.Settings
import android.view.*
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.ComposeView
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.app.NotificationCompat
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.lifecycle.*
import androidx.savedstate.*
import com.nexa.mobile.MainActivity
import com.nexa.mobile.R
import com.nexa.mobile.core.*
import com.nexa.mobile.ui.components.SquishySlime
import com.nexa.mobile.ui.theme.NexaTheme
import kotlinx.coroutines.*
import kotlin.math.roundToInt

/** Small independent character window, with a separate focusable, bounded chat window. */
class FloatingSlimeService : Service(), LifecycleOwner, ViewModelStoreOwner, SavedStateRegistryOwner {
    private val registry = LifecycleRegistry(this)
    private val saved = SavedStateRegistryController.create(this)
    private val models = ViewModelStore()
    override val lifecycle: Lifecycle get() = registry
    override val viewModelStore: ViewModelStore get() = models
    override val savedStateRegistry: SavedStateRegistry get() = saved.savedStateRegistry
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private lateinit var wm: WindowManager
    private lateinit var settings: NexaSettingsStore
    private var slime: ComposeView? = null
    private var panel: ComposeView? = null
    private var slimeParams: WindowManager.LayoutParams? = null
    private var panelParams: WindowManager.LayoutParams? = null
    private val dragging = mutableStateOf(false)
    private val dock = mutableIntStateOf(1)
    private var screenOn = true
    private var imeHeight = 0
    private var moveAnimator: android.animation.ValueAnimator? = null
    private var receiver: BroadcastReceiver? = null
    private fun dp(n: Int) = (n * resources.displayMetrics.density).roundToInt()

    override fun onCreate() {
        super.onCreate()
        saved.performAttach(); saved.performRestore(null)
        registry.handleLifecycleEvent(Lifecycle.Event.ON_CREATE)
        registry.handleLifecycleEvent(Lifecycle.Event.ON_START)
        registry.handleLifecycleEvent(Lifecycle.Event.ON_RESUME)
        wm = getSystemService(WINDOW_SERVICE) as WindowManager
        settings = NexaSettingsStore.get(this)
        NexaRuntime.initialize(this)
        startNotification()
        screenOn = (getSystemService(POWER_SERVICE) as PowerManager).isInteractive
        receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                screenOn = intent?.action != Intent.ACTION_SCREEN_OFF
                if (screenOn && settings.current.miniSlimeVisible) showSlime() else removeWindows()
            }
        }
        val filter = IntentFilter().apply { addAction(Intent.ACTION_SCREEN_ON); addAction(Intent.ACTION_SCREEN_OFF); addAction(Intent.ACTION_USER_PRESENT) }
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(receiver, filter, RECEIVER_NOT_EXPORTED) else registerReceiver(receiver, filter)
        scope.launch { settings.settings.collect { cfg ->
            if (cfg.miniSlimeVisible && screenOn && Settings.canDrawOverlays(this@FloatingSlimeService)) {
                showSlime(); updateSize()
            } else removeWindows()
        } }
        scope.launch { NexaBus.summonEvents.collect {
            if (Settings.canDrawOverlays(this@FloatingSlimeService)) {
                settings.update { it.copy(miniSlimeVisible = true) }
                if (screenOn) showSlime()
            }
        } }
    }
    @Suppress("DEPRECATION")
    private fun bounds(): Rect {
        if (Build.VERSION.SDK_INT >= 30) {
            val metrics = wm.currentWindowMetrics
            val i = metrics.windowInsets.getInsetsIgnoringVisibility(android.view.WindowInsets.Type.systemBars() or android.view.WindowInsets.Type.displayCutout())
            return Rect(i.left, i.top, metrics.bounds.width()-i.right, metrics.bounds.height()-i.bottom)
        }
        val metrics = android.util.DisplayMetrics(); wm.defaultDisplay.getMetrics(metrics)
        val insets = slime?.let { ViewCompat.getRootWindowInsets(it) }?.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout())
        return Rect(insets?.left ?: 0, insets?.top ?: dp(24), metrics.widthPixels-(insets?.right ?: 0), metrics.heightPixels-(insets?.bottom ?: 0))
    }
    private fun owners(view: ComposeView) {
        view.setViewTreeLifecycleOwner(this); view.setViewTreeViewModelStoreOwner(this); view.setViewTreeSavedStateRegistryOwner(this)
    }
    private fun layout(width: Int, height: Int, focus: Boolean = false) = WindowManager.LayoutParams(width, height,
        WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
        WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
            (if (focus) 0 else WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE), PixelFormat.TRANSLUCENT).apply {
        gravity = Gravity.TOP or Gravity.LEFT
        softInputMode = WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE
    }
    private fun showSlime() {
        if ((getSystemService(KEYGUARD_SERVICE) as KeyguardManager).isKeyguardLocked) { removeWindows(); return }
        if (slime != null || !Settings.canDrawOverlays(this)) return
        val cfg = settings.current; val b = bounds(); val size = dp((88*cfg.slimeScale).roundToInt())
        val p = layout(size, size).apply {
            x = (b.left + cfg.slimeX * (b.width()-size)).roundToInt()
            y = (b.top + cfg.slimeY * (b.height()-size)).roundToInt()
        }
        dock.intValue = if (cfg.slimeX < 0.5f) -1 else 1
        slimeParams = p
        val view = ComposeView(this).apply {
            owners(this)
            setContent { NexaTheme {
                val state by NexaBus.slimeState.collectAsState()
                val cfgState by settings.settings.collectAsState()
                val level by NexaBus.audioLevel.collectAsState()
                SquishySlime(Modifier.fillMaxSize()
                    .pointerInput(Unit) { detectTapGestures(onTap = { togglePanel() }, onDoubleTap = { WakeWordService.start(this@FloatingSlimeService, true) }, onLongPress = { settings.update { it.copy(miniSlimeVisible = false) } }) }
                    .pointerInput(Unit) { detectDragGestures(
                        onDragStart = { moveAnimator?.cancel(); dragging.value = true },
                        onDragEnd = { dragging.value = false; snap() },
                        onDragCancel = { dragging.value = false; snap() }
                    ) { change, amount ->
                        change.consume()
                        val bNow = bounds()
                        p.x = (p.x + amount.x.roundToInt()).coerceIn(bNow.left-dp(12), maxOf(bNow.left, bNow.right-p.width+dp(12)))
                        p.y = (p.y + amount.y.roundToInt()).coerceIn(bNow.top, maxOf(bNow.top, bNow.bottom-p.height))
                        runCatching { wm.updateViewLayout(this@apply, p) }; positionPanel()
                    } }, state, cfgState.lowPowerMode, dragging.value, dock.intValue, level)
            } }
        }
        slime = view
        try { wm.addView(view, p) } catch (_: Exception) { slime = null; stopSelf() }
    }
    private fun updateSize() {
        val p = slimeParams ?: return
        val size = dp((88*settings.current.slimeScale).roundToInt())
        if (p.width != size) { p.width = size; p.height = size; snap(false) }
    }
    private fun snap(animate: Boolean = true) {
        val p = slimeParams ?: return; val view = slime ?: return; val b = bounds()
        val left = p.x + p.width/2 < b.centerX()
        dock.intValue = if (left) -1 else 1
        val target = if (left) b.left-dp(10) else b.right-p.width+dp(10)
        p.y = p.y.coerceIn(b.top, maxOf(b.top,b.bottom-p.height))
        settings.update { it.copy(slimeX = if (left) 0f else 1f, slimeY = ((p.y-b.top).toFloat()/maxOf(1,b.height()-p.height)).coerceIn(0f,1f)) }
        moveAnimator?.cancel()
        if (animate) {
            moveAnimator = android.animation.ValueAnimator.ofInt(p.x, target).apply {
                duration = 230; interpolator = android.view.animation.OvershootInterpolator(0.8f)
                addUpdateListener { p.x = it.animatedValue as Int; runCatching { wm.updateViewLayout(view,p) }; positionPanel() }
                start()
            }
        } else { p.x = target; runCatching { wm.updateViewLayout(view,p) }; positionPanel() }
    }
    private fun togglePanel() { if (panel == null) showPanel() else closePanel() }
    private fun showPanel() {
        if (panel != null) return
        val b = bounds()
        val p = layout(minOf(dp(360),b.width()-dp(16)),minOf(dp(116),b.height()-dp(24)),true)
        panelParams = p
        val view = ComposeView(this).apply {
            owners(this)
            setContent { NexaTheme { FloatingChat(
                onMic = { WakeWordService.start(this@FloatingSlimeService,true) }) } }
            setOnKeyListener { _, keyCode, event -> if (keyCode == KeyEvent.KEYCODE_BACK && event.action == KeyEvent.ACTION_UP) { closePanel(); true } else false }
        }
        panel = view
        ViewCompat.setOnApplyWindowInsetsListener(view) { _, insets ->
            val bottom = insets.getInsets(WindowInsetsCompat.Type.ime()).bottom
            if (bottom != imeHeight) { imeHeight = bottom; positionPanel() }
            insets
        }
        positionPanel()
        try { wm.addView(view,p) } catch (_: Exception) { panel=null; panelParams=null }
    }
    private fun positionPanel() {
        val p = panelParams ?: return; val s = slimeParams ?: return; val b = bounds()
        val bottom = maxOf(b.top+dp(100), b.bottom-imeHeight)
        p.width = minOf(dp(360),b.width()-dp(16))
        p.height = minOf(dp(116),bottom-b.top-dp(16)).coerceAtLeast(dp(100))
        p.x = (if (dock.intValue < 0) s.x+s.width-dp(8) else s.x-p.width+dp(8)).coerceIn(b.left+dp(8),maxOf(b.left+dp(8),b.right-p.width-dp(8)))
        p.y = (if (s.y+p.height < bottom) s.y else s.y+s.height-p.height).coerceIn(b.top+dp(8),maxOf(b.top+dp(8),bottom-p.height-dp(8)))
        panel?.takeIf { it.isAttachedToWindow }?.let { runCatching { wm.updateViewLayout(it,p) } }
    }
    private fun closePanel() {
        panel?.let { runCatching { wm.removeView(it) } }; panel=null; panelParams=null; imeHeight=0
    }
    private fun removeWindows() {
        moveAnimator?.cancel(); closePanel()
        slime?.let { runCatching { wm.removeView(it) } }; slime=null; slimeParams=null
    }
    override fun onConfigurationChanged(newConfig: Configuration) { super.onConfigurationChanged(newConfig); removeWindows(); if (screenOn && settings.current.miniSlimeVisible) showSlime() }
    private fun startNotification() {
        val nm = getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(NotificationChannel("nexa_slime","Nexa companion",NotificationManager.IMPORTANCE_LOW))
        val open = PendingIntent.getActivity(this,0,Intent(this,MainActivity::class.java),PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val n = NotificationCompat.Builder(this,"nexa_slime").setSmallIcon(R.drawable.ic_nexa_notification).setContentTitle("Nexa companion")
            .setContentText("Tap slime to chat · Hold to hide · Wake phrase brings it back").setContentIntent(open).setOngoing(true).build()
        if (Build.VERSION.SDK_INT>=34) startForeground(1001,n,ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE) else startForeground(1001,n)
    }
    override fun onStartCommand(intent: Intent?,flags: Int,startId: Int): Int {
        if (intent?.action==ACTION_SHOW_SLIME) settings.update { it.copy(miniSlimeVisible=true) }
        if (intent?.action==ACTION_HIDE_SLIME) settings.update { it.copy(miniSlimeVisible=false) }
        return START_STICKY
    }
    override fun onDestroy() {
        receiver?.let { runCatching { unregisterReceiver(it) } }; removeWindows(); scope.cancel()
        registry.handleLifecycleEvent(Lifecycle.Event.ON_PAUSE); registry.handleLifecycleEvent(Lifecycle.Event.ON_STOP); registry.handleLifecycleEvent(Lifecycle.Event.ON_DESTROY)
        models.clear(); super.onDestroy()
    }
    override fun onBind(intent: Intent?): IBinder? = null
    companion object {
        const val ACTION_SHOW_SLIME="com.nexa.mobile.ACTION_SHOW_SLIME"
        const val ACTION_HIDE_SLIME="com.nexa.mobile.ACTION_HIDE_SLIME"
        fun start(context: Context) {
            if (!Settings.canDrawOverlays(context)) return
            try { androidx.core.content.ContextCompat.startForegroundService(context,Intent(context,FloatingSlimeService::class.java)) }
            catch (_: Exception) { NexaBus.voiceStatus.value="Open Nexa to show the floating companion" }
        }
    }
}

@Composable
private fun FloatingChat(onMic: () -> Unit) {
    val caption by NexaBus.playbackCaption.collectAsState()
    var draft by remember { mutableStateOf("") }
    Surface(shape=androidx.compose.foundation.shape.RoundedCornerShape(24.dp), color=Color(0xFF14232F)) {
        Column(Modifier.fillMaxSize().padding(8.dp), verticalArrangement=Arrangement.Center) {
            if (caption.isNotBlank()) Text(caption, color=Color(0xFFE5F5F8), maxLines=2, fontSize=12.sp)
            Row(Modifier.fillMaxWidth(), verticalAlignment=androidx.compose.ui.Alignment.CenterVertically) {
                OutlinedTextField(draft, { draft=it }, modifier=Modifier.weight(1f), placeholder={ Text("Ask Nexa…") }, singleLine=true)
                TextButton(onClick=onMic) { Text("Mic") }
                TextButton(onClick={ NexaBus.submitUserQuery(draft.trim()); draft="" }, enabled=draft.isNotBlank()) { Text("Send") }
            }
        }
    }
}
