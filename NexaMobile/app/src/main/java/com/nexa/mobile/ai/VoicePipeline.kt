package com.nexa.mobile.ai

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.speech.*
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import androidx.core.content.ContextCompat
import com.nexa.mobile.core.NexaBus
import com.nexa.mobile.core.NexaSettingsStore
import com.nexa.mobile.model.SlimeState
import kotlinx.coroutines.*
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import java.util.Locale
import java.util.UUID
import java.util.concurrent.atomic.AtomicInteger

/** One process-wide voice pipeline. SpeechRecognizer and TTS calls stay on Main. */
class VoicePipeline(context: Context) {
    private val app = context.applicationContext
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private val edge = EdgeTtsClient(app)
    private data class Speech(val text: String, val generation: Int)
    private val queue = Channel<Speech>(32)
    private val generation = AtomicInteger(0)
    private val pending = AtomicInteger(0)
    private val listenMutex = Mutex()
    private var preferSystemRecognition = false
    private var consumer: Job? = null
    private var playback: Job? = null
    private var recognizer: SpeechRecognizer? = null
    private var nativeTts: TextToSpeech? = null
    private val nativeReady = CompletableDeferred<Boolean>()
    private val audio = app.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private var focus: AudioFocusRequest? = null
    @Volatile var isSpeaking = false; private set
    @Volatile var isListening = false; private set

    init {
        scope.launch {
            nativeTts = TextToSpeech(app) { status ->
                scope.launch {
                    val ready = status == TextToSpeech.SUCCESS
                    if (ready) {
                        nativeTts?.setLanguage(Locale.forLanguageTag(settings().speechLanguage))
                        nativeTts?.setSpeechRate(1.04f)
                    }
                    if (!nativeReady.isCompleted) nativeReady.complete(ready)
                }
            }
        }
        consumer = scope.launch {
            for (item in queue) {
                try {
                    if (item.generation != generation.get()) continue
                    isSpeaking = true
                    NexaBus.updateSlimeState(SlimeState.SPEAKING)
                    runCatching { acquireFocus() }
                    playback = launch {
                        NexaBus.ttsStatus.value = "Connecting to Edge voice…"
                        val spoken = try { edge.speak(item.text, voice = settings().ttsVoice) { markPlayback(item.text) } }
                        catch(e: CancellationException) { throw e }
                        catch(_: Exception) { false }
                        if (!spoken && item.generation == generation.get()) {
                            NexaBus.ttsStatus.value = "Android voice fallback"
                            val nativeSpoke = try { speakNative(item.text) } catch(e: CancellationException) { throw e } catch(_: Exception) { false }
                            if (!nativeSpoke) NexaBus.ttsStatus.value = "No voice available. Install a system TTS voice in Android settings."
                        } else if (spoken) NexaBus.ttsStatus.value = "Edge voice"
                    }
                    playback?.join()
                } catch (e: CancellationException) {
                    if (!currentCoroutineContext().isActive) throw e
                } finally {
                    NexaBus.playbackCaption.value = ""
                    NexaBus.audioLevel.value = 0f
                    pending.decrementAndGet()
                    abandonFocus()
                    if (pending.get() <= 0) {
                        isSpeaking = false
                        NexaBus.audioLevel.value = 0f
                        if (!isListening) NexaBus.updateSlimeState(SlimeState.IDLE)
                    }
                }
            }
        }
    }

    private fun markPlayback(text: String) {
        NexaBus.playbackCaption.value = text
        NexaBus.audioLevel.value = 0.6f
    }

    private fun settings() = NexaSettingsStore.get(app).current
    fun speakChunk(text: String) {
        val clean = NvidiaNimClient.sanitizeSpoken(text)
        if (clean.isBlank()) return
        // Bound long replies and queue growth on small phones.
        clean.chunked(700).forEach {
            pending.incrementAndGet()
            if (!queue.trySend(Speech(it, generation.get())).isSuccess) pending.decrementAndGet()
        }
    }
    fun stopSpeaking() {
        generation.incrementAndGet()
        scope.launch {
            while (queue.tryReceive().isSuccess) pending.decrementAndGet()
            playback?.cancelAndJoin()
            edge.stop()
            nativeTts?.stop()
            isSpeaking = false
            abandonFocus()
            NexaBus.audioLevel.value = 0f
        }
    }
    suspend fun awaitIdle() {
        while (pending.get() > 0 || isSpeaking) delay(50)
    }
    private fun acquireFocus() {
        focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
            .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANT).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
            .setOnAudioFocusChangeListener { if (it == AudioManager.AUDIOFOCUS_LOSS) stopSpeaking() }.build()
        audio.requestAudioFocus(focus!!)
    }
    private fun abandonFocus() { focus?.let { audio.abandonAudioFocusRequest(it) }; focus = null }

    private suspend fun speakNative(text: String): Boolean {
        if (withTimeoutOrNull(4_000) { nativeReady.await() } != true) { return false }
        val engine = nativeTts ?: return false
        val language = engine.setLanguage(Locale.forLanguageTag(settings().speechLanguage))
        if (language < TextToSpeech.LANG_AVAILABLE) { return false }
        val done = CompletableDeferred<Boolean>()
        val id = UUID.randomUUID().toString()
        engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) { if (utteranceId == id) markPlayback(text) }
            override fun onDone(utteranceId: String?) { if (utteranceId == id) done.complete(true) }
            @Deprecated("Deprecated in Java")
            override fun onError(utteranceId: String?) { if (utteranceId == id) done.complete(false) }
        })
        if (engine.speak(text, TextToSpeech.QUEUE_FLUSH, null, id) == TextToSpeech.ERROR) return false
        return try { withTimeoutOrNull(60_000) { done.await() } ?: false }
        finally { engine.stop() }
    }

    suspend fun listenOnce(timeoutMs: Long = 18_000): String? = listenMutex.withLock {
        val alreadyUsingSystem = preferSystemRecognition
        val transcript = listenAttempt(timeoutMs)
        if (transcript.isNullOrBlank() && !alreadyUsingSystem && preferSystemRecognition) listenAttempt(timeoutMs) else transcript
    }

    private suspend fun listenAttempt(timeoutMs: Long): String? = withContext(Dispatchers.Main.immediate) {
            stopSpeaking()
            playback?.join()
            isListening = true
            NexaBus.updateSlimeState(SlimeState.LISTENING)
            NexaBus.updateLiveCaption("Listening…")
            val result = CompletableDeferred<String?>()
            try {
                if (ContextCompat.checkSelfPermission(app, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                    NexaBus.voiceStatus.value = "Microphone permission required"
                    return@withContext null
                }
                if (!SpeechRecognizer.isRecognitionAvailable(app)) {
                    NexaBus.voiceStatus.value = "No speech recognizer installed. Enable a speech service in Android settings."
                    return@withContext null
                }
                val local = !preferSystemRecognition && Build.VERSION.SDK_INT >= 31 && SpeechRecognizer.isOnDeviceRecognitionAvailable(app)
                val sr = if (local) SpeechRecognizer.createOnDeviceSpeechRecognizer(app) else SpeechRecognizer.createSpeechRecognizer(app)
                recognizer = sr
                sr.setRecognitionListener(object : RecognitionListener {
                    override fun onReadyForSpeech(params: Bundle?) { NexaBus.voiceStatus.value = if (local) "Listening · on device" else "Listening · system speech service" }
                    override fun onBeginningOfSpeech() {}
                    override fun onRmsChanged(rmsdB: Float) { NexaBus.audioLevel.value = (rmsdB / 12f).coerceIn(0f, 1f) }
                    override fun onBufferReceived(buffer: ByteArray?) {}
                    override fun onEndOfSpeech() { NexaBus.voiceStatus.value = "Transcribing…" }
                    override fun onEvent(eventType: Int, params: Bundle?) {}
                    override fun onPartialResults(partialResults: Bundle?) {
                        partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()?.let { NexaBus.updateLiveCaption(it) }
                    }
                    override fun onResults(results: Bundle?) {
                        val text = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()?.trim()
                        NexaBus.voiceStatus.value = if (text.isNullOrBlank()) "No speech heard. Tap to try again." else "Speech captured"
                        result.complete(text?.takeIf { it.isNotBlank() })
                    }
                    override fun onError(error: Int) {
                        // Android can expose an on-device service before the selected language is installed.
                        if (local && (error == 12 || error == 13)) {
                            preferSystemRecognition = true
                            NexaBus.voiceStatus.value = "Using system speech service for this language…"
                            result.complete(null)
                            return
                        }
                        NexaBus.voiceStatus.value = when (error) {
                            SpeechRecognizer.ERROR_RECOGNIZER_BUSY -> "Speech service busy. Close other microphone apps and try again."
                            SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "Microphone access denied"
                            SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "Speech network unavailable. Check connection or install offline speech."
                            SpeechRecognizer.ERROR_NO_MATCH, SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "No speech heard. Try again."
                            SpeechRecognizer.ERROR_AUDIO -> "Microphone unavailable. Check calls and other recording apps."
                            else -> "Speech service error $error. Tap to retry."
                        }
                        result.complete(null)
                    }
                })
                sr.startListening(Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE, settings().speechLanguage)
                    putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                    putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 1100L)
                    putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS, 750L)
                    putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
                })
                withTimeoutOrNull(timeoutMs) { result.await() }.also {
                    if (!result.isCompleted) NexaBus.voiceStatus.value = "Listening timed out. Tap to retry."
                }
            } catch (e: CancellationException) { throw e }
            catch (e: Exception) { NexaBus.voiceStatus.value = "Speech unavailable: ${e.message}"; null }
            finally {
                recognizer?.cancel(); recognizer?.destroy(); recognizer = null
                isListening = false
                NexaBus.updateLiveCaption("")
                NexaBus.audioLevel.value = 0f
                NexaBus.updateSlimeState(SlimeState.IDLE)
            }
    }
    fun release() {
        scope.launch {
            stopSpeaking()
            consumer?.cancelAndJoin()
            recognizer?.destroy(); nativeTts?.shutdown()
            scope.cancel()
        }
    }
}
