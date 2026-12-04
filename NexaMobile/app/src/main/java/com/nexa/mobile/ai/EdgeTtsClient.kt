package com.nexa.mobile.ai

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import com.nexa.mobile.core.NexaBus
import kotlinx.coroutines.*
import okhttp3.*
import okio.ByteString
import java.io.ByteArrayOutputStream
import java.io.File
import java.security.MessageDigest
import java.text.SimpleDateFormat
import java.util.*
import java.util.concurrent.TimeUnit

/** Edge read-aloud protocol, with a bounded reconnect and local voice fallback in VoicePipeline. */
class EdgeTtsClient(private val context: Context) {
    private val client = OkHttpClient.Builder().connectTimeout(5, TimeUnit.SECONDS).readTimeout(10, TimeUnit.SECONDS).build()
    @Volatile private var player: MediaPlayer? = null
    @Volatile private var socket: WebSocket? = null
    private var clockOffset = 0L

    suspend fun speak(text: String, voice: String = DEFAULT_VOICE, onPlayback: () -> Unit = {}): Boolean = withContext(Dispatchers.IO) {
        for (attempt in 0..1) {
            ensureActive()
            val bytes = synthesize(text, voice)
            if (bytes != null && bytes.isNotEmpty()) {
                NexaBus.ttsStatus.value = "Speaking · Edge"
                return@withContext play(bytes, onPlayback)
            }
            if (attempt == 0) delay(300)
        }
        false
    }
    fun stop() {
        socket?.cancel(); socket = null
        player?.let { runCatching { it.stop() }; runCatching { it.release() } }; player = null
    }
    private fun gec(): String = EdgeToken.generate(System.currentTimeMillis() + clockOffset)
    private suspend fun synthesize(text: String, voice: String): ByteArray? {
        val done = CompletableDeferred<ByteArray?>()
        val out = ByteArrayOutputStream()
        val id = UUID.randomUUID().toString().replace("-", "")
        val url = "$ENDPOINT?TrustedClientToken=$TOKEN&ConnectionId=$id&Sec-MS-GEC=${gec()}&Sec-MS-GEC-Version=2-$CHROMIUM"
        val request = Request.Builder().url(url)
            .header("Origin", "chrome-extension://jdiccldimpdaibmpdkjnbmckianbfold")
            .header("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/143.0.0.0 Safari/537.36 Edg/$CHROMIUM")
            .header("Cookie", "muid=${UUID.randomUUID().toString().replace("-", "").uppercase()};")
            .header("Pragma", "no-cache").header("Cache-Control", "no-cache").build()
        val ws = client.newWebSocket(request, object : WebSocketListener() {
            override fun onOpen(webSocket: WebSocket, response: Response) {
                val timestamp = SimpleDateFormat("EEE MMM dd yyyy HH:mm:ss 'GMT+0000 (Coordinated Universal Time)'", Locale.US).apply { timeZone = TimeZone.getTimeZone("UTC") }.format(Date())
                webSocket.send("X-Timestamp:$timestamp\r\nContent-Type:application/json; charset=utf-8\r\nPath:speech.config\r\n\r\n" +
                    """{"context":{"synthesis":{"audio":{"metadataoptions":{"sentenceBoundaryEnabled":"false","wordBoundaryEnabled":"false"},"outputFormat":"audio-24khz-48kbitrate-mono-mp3"}}}}""")
                val ssml = "<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='en-US'><voice name='${escape(voice)}'><prosody pitch='+5Hz' rate='+6%' volume='+0%'>${escape(text)}</prosody></voice></speak>"
                webSocket.send("X-RequestId:$id\r\nContent-Type:application/ssml+xml\r\nX-Timestamp:${timestamp}Z\r\nPath:ssml\r\n\r\n$ssml")
            }
            override fun onMessage(webSocket: WebSocket, text: String) {
                if (text.contains("Path:turn.end")) done.complete(out.toByteArray().takeIf { it.isNotEmpty() })
            }
            override fun onMessage(webSocket: WebSocket, bytes: ByteString) {
                if (bytes.size < 2) return
                val size = ((bytes[0].toInt() and 255) shl 8) or (bytes[1].toInt() and 255)
                if (size + 2 > bytes.size) return
                val header = bytes.substring(2, size + 2).utf8()
                if (header.contains("Path:audio") && out.size() < 4_000_000) out.write(bytes.substring(size + 2).toByteArray())
            }
            override fun onFailure(webSocket: WebSocket, t: Throwable, response: Response?) {
                response?.header("Date")?.let { date ->
                    runCatching { SimpleDateFormat("EEE, dd MMM yyyy HH:mm:ss z", Locale.US).parse(date)?.time?.let { clockOffset = it - System.currentTimeMillis() } }
                }
                NexaBus.ttsStatus.value = "Edge unavailable${response?.code?.let { " (HTTP $it)" }.orEmpty()}"
                done.complete(null)
            }
            override fun onClosed(webSocket: WebSocket, code: Int, reason: String) { done.complete(null) }
        })
        socket = ws
        return try { withTimeoutOrNull(8_000) { done.await() } }
        finally { ws.cancel(); if (socket === ws) socket = null }
    }
    private suspend fun play(bytes: ByteArray, onPlayback: () -> Unit): Boolean = withContext(Dispatchers.Main.immediate) {
        val file = withContext(Dispatchers.IO) { File.createTempFile("nexa_voice_", ".mp3", context.cacheDir).apply { writeBytes(bytes) } }
        val mp = MediaPlayer()
        player = mp
        val done = CompletableDeferred<Boolean>()
        try {
            mp.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANT).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
            mp.setDataSource(file.absolutePath)
            mp.setOnCompletionListener { done.complete(true) }
            mp.setOnErrorListener { _, _, _ -> done.complete(false); true }
            mp.setOnPreparedListener { it.start(); onPlayback() }
            mp.prepareAsync()
            withTimeoutOrNull(60_000) { done.await() } ?: false
        } catch (e: CancellationException) { throw e }
        catch (_: Exception) { false }
        finally { runCatching { mp.release() }; if (player === mp) player = null; file.delete() }
    }
    private fun escape(s: String) = s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("'", "&apos;").replace("\"", "&quot;")
    companion object {
        const val DEFAULT_VOICE = "en-US-AvaNeural"
        private const val ENDPOINT = "wss://speech.platform.bing.com/consumer/speech/synthesize/readaloud/edge/v1"
        private const val TOKEN = ""
        private const val CHROMIUM = "143.0.3650.75"
    }
}
