package com.nexa.mobile.ai

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.*
import androidx.core.content.ContextCompat
import com.k2fsa.sherpa.onnx.*
import com.nexa.mobile.core.NexaBus
import kotlinx.coroutines.*

/** Real offline keyword spotting. No noise/energy substitute for a wake phrase. */
class SherpaKwsEngine(context: Context, private val onWake: () -> Unit) {
    private val app = context.applicationContext
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private var job: Job? = null
    private var spotter: KeywordSpotter? = null
    @Volatile private var recorder: AudioRecord? = null
    val isRunning: Boolean get() = job?.isActive == true

    fun start() {
        if (isRunning) return
        if (ContextCompat.checkSelfPermission(app, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            NexaBus.wakeStatus.value = "Microphone permission required"; return
        }
        job = scope.launch {
            var stream: OnlineStream? = null
            var record: AudioRecord? = null
            try {
                NexaBus.wakeStatus.value = "Loading wake word model…"
                val kws = spotter ?: KeywordSpotter(app.assets, KeywordSpotterConfig(
                    featConfig = FeatureConfig(sampleRate = 16000, featureDim = 80),
                    modelConfig = OnlineModelConfig(
                        transducer = OnlineTransducerModelConfig(
                            encoder = "sherpa-kws/encoder.onnx", decoder = "sherpa-kws/decoder.onnx", joiner = "sherpa-kws/joiner.onnx"),
                        tokens = "sherpa-kws/tokens.txt", numThreads = 1, modelType = "zipformer2", provider = "cpu"),
                    keywordsFile = "sherpa-kws/keywords.txt", keywordsScore = 1.5f, keywordsThreshold = 0.30f
                )).also { spotter = it }
                stream = kws.createStream()
                val min = AudioRecord.getMinBufferSize(16000, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT)
                check(min > 0) { "Unsupported microphone format" }
                record = AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION, 16000, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, maxOf(min * 2, 6400))
                check(record.state == AudioRecord.STATE_INITIALIZED) { "Microphone unavailable" }
                recorder = record
                val pcm = ShortArray(800)
                val floats = FloatArray(pcm.size)
                record.startRecording()
                check(record.recordingState == AudioRecord.RECORDSTATE_RECORDING) { "Android did not start microphone capture" }
                NexaBus.wakeStatus.value = "Listening for Hey Nexa · offline"
                var lastWake = -2500L
                while (isActive) {
                    val n = record.read(pcm, 0, pcm.size)
                    if (n < 0) error("Microphone read failed ($n)")
                    if (n == 0) { delay(30); continue }
                    for (i in 0 until n) floats[i] = pcm[i] / 32768f
                    stream.acceptWaveform(if (n == floats.size) floats else floats.copyOf(n), 16000)
                    while (kws.isReady(stream)) kws.decode(stream)
                    if (kws.getResult(stream).keyword.isNotBlank()) {
                        kws.reset(stream)
                        val now = android.os.SystemClock.elapsedRealtime()
                        if (now - lastWake > 2500) { lastWake = now; onWake() }
                    }
                }
            } catch (e: CancellationException) { throw e }
            catch (e: Throwable) { NexaBus.wakeStatus.value = "Wake unavailable: ${e.message}. Use the microphone button." }
            finally {
                runCatching { record?.stop() }; runCatching { record?.release() }
                recorder = null
                stream?.release()
            }
        }
    }
    suspend fun pause() {
        runCatching { recorder?.stop() }
        job?.cancelAndJoin(); job = null
        NexaBus.wakeStatus.value = "Wake paused during conversation"
    }
    fun resume() = start()
    suspend fun stop() {
        pause(); spotter?.release(); spotter = null
        NexaBus.wakeStatus.value = "Wake word off"
    }
    fun release() { scope.launch { stop(); scope.cancel() } }
}
