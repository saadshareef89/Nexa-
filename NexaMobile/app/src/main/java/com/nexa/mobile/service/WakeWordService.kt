package com.nexa.mobile.service

import android.Manifest
import android.app.*
import android.content.*
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.os.*
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.nexa.mobile.MainActivity
import com.nexa.mobile.R
import com.nexa.mobile.ai.SherpaKwsEngine
import com.nexa.mobile.core.*
import com.nexa.mobile.model.*
import kotlinx.coroutines.*
import kotlinx.coroutines.sync.withLock
import java.util.concurrent.atomic.AtomicBoolean

/** User-started microphone FGS. No boot-time/background permission bypass. */
class WakeWordService : Service() {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private val busy = AtomicBoolean(false)
    private lateinit var kws: SherpaKwsEngine
    private lateinit var settings: NexaSettingsStore
    private var wakeLock: PowerManager.WakeLock? = null
    private var renewal: Job? = null
    private var shuttingDown = false
    override fun onCreate() {
        super.onCreate()
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) { stopSelf(); return }
        try { startNotification() } catch (_: Exception) { NexaBus.voiceStatus.value = "Open Nexa to start microphone access"; stopSelf(); return }
        NexaRuntime.initialize(this)
        settings = NexaSettingsStore.get(this)
        kws = SherpaKwsEngine(this) { scope.launch { trigger(true) } }
        NexaBus.voiceStatus.value = "Voice ready"
        scope.launch {
            settings.settings.collect { cfg ->
                if (cfg.wakeWordEnabled) {
                    if (renewal == null) renewal = launch {
                        val pm = getSystemService(POWER_SERVICE) as PowerManager
                        wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "Nexa::UserEnabledWakeWord").apply { setReferenceCounted(false) }
                        while (isActive) { wakeLock?.acquire(10 * 60_000L); delay(8 * 60_000L) }
                    }
                    if (!busy.get() && !NexaRuntime.voice.isSpeaking && !NexaRuntime.voice.isListening) kws.start()
                } else {
                    renewal?.cancel(); renewal = null
                    if (wakeLock?.isHeld == true) wakeLock?.release()
                    if (!busy.get()) kws.stop()
                }
            }
        }
        scope.launch { NexaBus.micTriggerEvents.collect { trigger(false) } }
        scope.launch { NexaBus.speechTestEvents.collect {
            if (busy.get()) return@collect
            kws.pause()
            NexaRuntime.voice.speakChunk("Hi, I'm Nexa. Your voice is ready.")
            NexaRuntime.voice.awaitIdle()
            if (settings.current.wakeWordEnabled) kws.resume()
        } }
        scope.launch { NexaBus.slimeState.collect { state ->
            if (!busy.get()) {
                if (state == SlimeState.IDLE && settings.current.wakeWordEnabled) kws.resume()
                else if (state != SlimeState.IDLE) kws.pause()
            }
        } }
    }
    private fun trigger(fromWake: Boolean) {
        if (!::kws.isInitialized || !busy.compareAndSet(false, true)) return
        scope.launch {
            try {
                withTimeout(150_000) {
                  NexaRuntime.turnMutex.withLock {
                    kws.pause()
                    if (fromWake) {
                        settings.update { it.copy(miniSlimeVisible = true) }
                        NexaBus.summonEvents.tryEmit(Unit)
                        if (android.provider.Settings.canDrawOverlays(this@WakeWordService)) runCatching { FloatingSlimeService.start(this@WakeWordService) }
                    }
                    val text = NexaRuntime.voice.listenOnce()
                    if (!text.isNullOrBlank()) {
                        NexaBus.addMessage(ChatMessage(role = "user", text = text, source = BrainSource.SYSTEM))
                        NexaBus.addMessage(NexaRuntime.brain.processQuery(text))
                        NexaRuntime.voice.awaitIdle()
                    }
                  }
                }
            } catch (e: CancellationException) {
                NexaRuntime.voice.stopSpeaking()
                if (e !is TimeoutCancellationException) throw e
                NexaBus.voiceStatus.value = "Voice turn timed out. Tap to retry."
            } catch (e: Exception) { NexaBus.voiceStatus.value = "Voice error: ${e.message}" }
            finally {
                busy.set(false)
                NexaBus.updateSlimeState(SlimeState.IDLE)
                if (!shuttingDown && settings.current.wakeWordEnabled) kws.resume()
            }
        }
    }
    private fun startNotification() {
        val nm = getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(NotificationChannel(CHANNEL, "Nexa voice", NotificationManager.IMPORTANCE_LOW))
        val open = PendingIntent.getActivity(this, 1, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val listen = PendingIntent.getForegroundService(this, 2, Intent(this, WakeWordService::class.java).setAction(ACTION_LISTEN), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val stop = PendingIntent.getService(this, 3, Intent(this, WakeWordService::class.java).setAction(ACTION_STOP), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val n = NotificationCompat.Builder(this, CHANNEL).setSmallIcon(R.drawable.ic_nexa_notification).setContentTitle("Nexa voice")
            .setContentText("Wake word when enabled • Tap mic to talk").setContentIntent(open).setOngoing(true)
            .addAction(0, "Microphone", listen).addAction(0, "Stop listening", stop).build()
        if (Build.VERSION.SDK_INT >= 30) startForeground(1002, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE) else startForeground(1002, n)
    }
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_LISTEN -> trigger(false)
            ACTION_STOP -> { if (::settings.isInitialized) settings.update { it.copy(wakeWordEnabled = false) }; stopSelf() }
        }
        // The user must restart after a force-stop/OEM shutdown. Do not silently reopen the microphone.
        return START_NOT_STICKY
    }
    override fun onDestroy() {
        shuttingDown = true
        if (::kws.isInitialized) kws.release()
        if (::kws.isInitialized) NexaRuntime.voice.stopSpeaking()
        renewal?.cancel()
        if (wakeLock?.isHeld == true) wakeLock?.release()
        scope.cancel()
        NexaBus.voiceStatus.value = "Voice service stopped. Open Nexa to restart."
        super.onDestroy()
    }
    override fun onBind(intent: Intent?): IBinder? = null
    companion object {
        private const val CHANNEL = "nexa_voice"
        const val ACTION_LISTEN = "com.nexa.mobile.LISTEN"
        const val ACTION_STOP = "com.nexa.mobile.STOP_VOICE"
        fun start(context: Context, listen: Boolean = false) {
            if (ContextCompat.checkSelfPermission(context, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                NexaBus.voiceStatus.value = "Grant microphone permission in Nexa Settings"; return
            }
            try { ContextCompat.startForegroundService(context, Intent(context, WakeWordService::class.java).apply { if (listen) action = ACTION_LISTEN }) }
            catch (_: Exception) { NexaBus.voiceStatus.value = "Android blocked background microphone start. Open Nexa, then tap the microphone." }
        }
    }
}
