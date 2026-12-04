package com.nexa.mobile.ai

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.util.Log
import com.nexa.mobile.model.ChatMessage
import com.nexa.mobile.model.VisualCard
import com.nexa.mobile.model.VisualCardParser
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.delay
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONArray
import org.json.JSONObject
import java.io.BufferedReader
import java.io.InputStreamReader
import java.util.concurrent.TimeUnit

class NimUnavailableException(message: String, cause: Throwable? = null) : Exception(message, cause)

/**
 * NVIDIA NIM (Nemotron) OpenAI-compatible SSE streaming client with tool-calling loop.
 */
class NvidiaNimClient(private val context: Context) {

    data class NimResult(
        val spokenText: String,
        val displayText: String,
        val cards: List<VisualCard>
    )

    private val client = OkHttpClient.Builder()
        .connectTimeout(6, TimeUnit.SECONDS)
        .readTimeout(45, TimeUnit.SECONDS)
        .callTimeout(90, TimeUnit.SECONDS)
        .writeTimeout(10, TimeUnit.SECONDS)
        .build()

    fun isNetworkAvailable(): Boolean {
        val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return false
        val network = cm.activeNetwork ?: return false
        val caps = cm.getNetworkCapabilities(network) ?: return false
        return caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
    }

    suspend fun chatWithTools(
        apiKey: String,
        model: String,
        userQuery: String,
        history: List<ChatMessage>,
        toolExecutor: ToolExecutor,
        onSpeakChunk: (String) -> Unit,
        onLiveCaption: (String) -> Unit
    ): NimResult = withContext(Dispatchers.IO) {
        if (apiKey.isBlank()) {
            throw NimUnavailableException("NVIDIA API key is not configured.")
        }
        if (!isNetworkAvailable()) {
            throw NimUnavailableException("Device is offline.")
        }

        val messages = JSONArray()
        messages.put(JSONObject().put("role", "system").put("content", SYSTEM_PROMPT))

        history.let { if (it.lastOrNull()?.role == "user" && it.lastOrNull()?.text == userQuery) it.dropLast(1) else it }.takeLast(8).forEach { msg ->
            if (msg.role == "user" || msg.role == "assistant") {
                messages.put(JSONObject().put("role", msg.role).put("content", msg.text))
            }
        }
        messages.put(JSONObject().put("role", "user").put("content", userQuery))

        val tools = ToolRegistry.toOpenAiToolsJson()
        val collectedCards = mutableListOf<VisualCard>()
        var finalSpoken = ""
        var finalDisplay = ""

        for (step in 0 until MAX_TOOL_STEPS) {
            val payload = JSONObject()
                .put("model", model.ifBlank { DEFAULT_MODEL })
                .put("messages", messages)
                .put("tools", tools)
                .put("tool_choice", "auto")
                .put("temperature", 0.6)
                .put("max_tokens", 1024)
                .put("stream", true)

            val stepResult = executeStreamingStep(
                apiKey = apiKey,
                payload = payload,
                onSpeakChunk = onSpeakChunk,
                onLiveCaption = onLiveCaption
            )

            if (stepResult.toolCalls.isNotEmpty()) {
                val assistantMsg = JSONObject()
                    .put("role", "assistant")
                    .put("content", stepResult.rawContent.ifBlank { JSONObject.NULL })
                    .put("tool_calls", stepResult.toOpenAiToolCallsJson())
                messages.put(assistantMsg)

                for (tc in stepResult.toolCalls) {
                    val toolRes = runCatching {
                        toolExecutor.executeTool(tc.name, tc.arguments)
                    }.getOrElse { err ->
                        com.nexa.mobile.model.ToolResult(false, "Tool error: ${err.message}")
                    }

                    if (!toolRes.displayCardJson.isNullOrBlank()) {
                        collectedCards.addAll(VisualCardParser.parse(toolRes.displayCardJson))
                    }

                    messages.put(
                        JSONObject()
                            .put("role", "tool")
                            .put("tool_call_id", tc.id)
                            .put("content", toolRes.output)
                    )
                }
                continue
            }

            val (spoken, display) = extractSpeakAndDisplay(stepResult.rawContent)
            finalSpoken = spoken
            finalDisplay = display
            break
        }

        if (finalSpoken.isBlank() && finalDisplay.isBlank()) {
            throw NimUnavailableException("NVIDIA NIM returned an empty response.")
        }

        NimResult(
            spokenText = finalSpoken.ifBlank { sanitizeSpoken(finalDisplay) },
            displayText = finalDisplay.ifBlank { finalSpoken },
            cards = collectedCards
        )
    }

    /** Performs a real small inference against the selected model, never logs the key. */
    suspend fun testConnection(apiKey: String, model: String): String = withContext(Dispatchers.IO) {
        if (apiKey.isBlank()) return@withContext "Enter an API key first."
        if (model.isBlank()) return@withContext "Enter a model identifier first."
        if (apiKey.trim().any { it.code !in 33..126 }) return@withContext "Paste the API key without spaces, line breaks or hidden characters."
        awaitRequestSlot()
        val payload = JSONObject().put("model", model).put("stream", false).put("max_tokens", 32)
            .put("messages", JSONArray().put(JSONObject().put("role", "user").put("content", "Reply OK.")))
        val request = Request.Builder().url(NIM_CHAT_URL).header("Authorization", "Bearer ${apiKey.trim()}")
            .post(payload.toString().toRequestBody(JSON_MEDIA)).build()
        try {
            client.newBuilder().callTimeout(20, TimeUnit.SECONDS).build().newCall(request).execute().use { response ->
                when (response.code) {
                    200 -> if (runCatching { JSONObject(response.body?.string().orEmpty()).optJSONArray("choices")?.length() ?: 0 }.getOrDefault(0) > 0)
                        "Connected. Key and selected model accepted." else "Server responded, but returned no choices."
                    401, 403 -> "API key rejected (HTTP ${response.code})."
                    404 -> "Model not found or unavailable for this key."
                    429 -> "Rate limited. Wait and test again."
                    else -> "Connection test returned HTTP ${response.code}. Check model access and retry."
                }
            }
        } catch (e: Exception) { "Connection failed: ${e.javaClass.simpleName}. Check internet and try again." }
    }

    private data class ToolCallDelta(
        val index: Int,
        var id: String = "",
        var name: String = "",
        val argsBuilder: StringBuilder = StringBuilder()
    ) {
        val arguments: String get() = argsBuilder.toString().ifBlank { "{}" }
    }

    private data class StreamStepResult(
        val rawContent: String,
        val toolCalls: List<ToolCallDelta>
    ) {
        fun toOpenAiToolCallsJson(): JSONArray {
            val arr = JSONArray()
            for (tc in toolCalls) {
                arr.put(
                    JSONObject()
                        .put("id", tc.id.ifBlank { "call_${tc.index}" })
                        .put("type", "function")
                        .put(
                            "function",
                            JSONObject()
                                .put("name", tc.name)
                                .put("arguments", tc.arguments)
                        )
                )
            }
            return arr
        }
    }

    private suspend fun executeStreamingStep(
        apiKey: String,
        payload: JSONObject,
        onSpeakChunk: (String) -> Unit,
        onLiveCaption: (String) -> Unit
    ): StreamStepResult {
        currentCoroutineContext().ensureActive()
        awaitRequestSlot()
        currentCoroutineContext().ensureActive()
        val req = Request.Builder()
            .url(NIM_CHAT_URL)
            .addHeader("Authorization", "Bearer $apiKey")
            .addHeader("Content-Type", "application/json")
            .post(payload.toString().toRequestBody(JSON_MEDIA))
            .build()

        val response = try {
            client.newCall(req).execute()
        } catch (t: Throwable) {
            throw NimUnavailableException("NIM request failed: ${t.message}", t)
        }

        response.use { resp ->
            if (!resp.isSuccessful) {
                val errBody = runCatching { resp.body?.string()?.take(240) }.getOrNull().orEmpty()
                if (resp.code == 429) {
                    val seconds = resp.header("Retry-After")?.toLongOrNull()?.coerceIn(2, 300) ?: 60L
                    gate.withLock { nextRequestAt = maxOf(nextRequestAt, android.os.SystemClock.elapsedRealtime() + seconds * 1000) }
                }
                throw NimUnavailableException(when (resp.code) {
                    401, 403 -> "API key rejected (HTTP ${resp.code}). Test the key in Settings."
                    404 -> "Model unavailable. Check the model identifier in Settings."
                    429 -> "NVIDIA rate limit reached. Wait before retrying, or use Adaptive/local mode."
                    else -> "NVIDIA HTTP ${resp.code}. Try again later."
                })
            }

            val body = resp.body ?: throw NimUnavailableException("Empty NIM response body.")
            val reader = BufferedReader(InputStreamReader(body.byteStream()))
            val rawBuilder = StringBuilder()
            val toolMap = linkedMapOf<Int, ToolCallDelta>()
            val speakChunker = LiveSpeakChunker(onSpeakChunk, onLiveCaption)

            while (true) {
                val line = reader.readLine() ?: break
                if (!line.startsWith("data:")) continue
                val data = line.removePrefix("data:").trim()
                if (data == "[DONE]") break
                if (data.isEmpty()) continue

                val obj = runCatching { JSONObject(data) }.getOrNull() ?: continue
                val choices = obj.optJSONArray("choices") ?: continue
                if (choices.length() == 0) continue
                val delta = choices.getJSONObject(0).optJSONObject("delta") ?: continue

                if (delta.has("content") && !delta.isNull("content")) {
                    val token = delta.optString("content", "")
                    if (token.isNotEmpty()) {
                        rawBuilder.append(token)
                        speakChunker.feed(token)
                    }
                }

                val tcArray = delta.optJSONArray("tool_calls")
                if (tcArray != null) {
                    for (i in 0 until tcArray.length()) {
                        val tcObj = tcArray.getJSONObject(i)
                        val idx = tcObj.optInt("index", i)
                        val entry = toolMap.getOrPut(idx) { ToolCallDelta(idx) }
                        tcObj.optString("id", "").takeIf { it.isNotBlank() }?.let { entry.id = it }
                        val fn = tcObj.optJSONObject("function")
                        if (fn != null) {
                            fn.optString("name", "").takeIf { it.isNotBlank() }?.let { entry.name = it }
                            fn.optString("arguments", "").takeIf { it.isNotEmpty() }?.let { entry.argsBuilder.append(it) }
                        }
                    }
                }
            }

            speakChunker.finish()
            return StreamStepResult(
                rawContent = rawBuilder.toString(),
                toolCalls = toolMap.values.filter { it.name.isNotBlank() }
            )
        }
    }

    private class LiveSpeakChunker(
        private val onChunk: (String) -> Unit,
        private val onLiveCaption: (String) -> Unit
    ) {
        private enum class State { SCAN, IN_THINK, IN_SPEAK, STOPPED }
        private var state = State.SCAN
        private val buf = StringBuilder()
        private val speakBuf = StringBuilder()
        private val fullCaption = StringBuilder()

        fun feed(token: String) {
            if (state == State.STOPPED) return
            buf.append(token)
            while (buf.isNotEmpty()) {
                when (state) {
                    State.SCAN -> {
                        val s = buf.toString().trimStart()
                        if (s.isEmpty()) return
                        val low = s.lowercase()
                        when {
                            low.startsWith("<think>") -> {
                                replaceBuf(s.substring(7))
                                state = State.IN_THINK
                            }
                            low.startsWith("<speak>") -> {
                                replaceBuf(s.substring(7))
                                state = State.IN_SPEAK
                            }
                            low.startsWith("<display>") || low.startsWith("<tool_call>") -> {
                                buf.clear()
                                state = State.STOPPED
                                return
                            }
                            low.startsWith("<") && s.length < 12 -> return
                            else -> {
                                replaceBuf(s)
                                state = State.IN_SPEAK
                            }
                        }
                    }
                    State.IN_THINK -> {
                        val idx = buf.indexOf("</think>", ignoreCase = true)
                        if (idx >= 0) {
                            replaceBuf(buf.substring(idx + 8))
                            state = State.SCAN
                        } else {
                            if (buf.length > 12) buf.delete(0, buf.length - 12)
                            return
                        }
                    }
                    State.IN_SPEAK -> {
                        val stopIdx = findSpeakStop(buf.toString())
                        if (stopIdx >= 0) {
                            speakBuf.append(buf.substring(0, stopIdx))
                            flushSpeak(force = true)
                            buf.clear()
                            state = State.STOPPED
                            return
                        }
                        if (buf.length > 16) {
                            val ready = buf.substring(0, buf.length - 16)
                            buf.delete(0, buf.length - 16)
                            speakBuf.append(ready)
                            flushSpeak(force = false)
                        }
                        return
                    }
                    State.STOPPED -> return
                }
            }
        }

        fun finish() {
            if (state == State.IN_SPEAK && buf.isNotEmpty()) {
                val stopIdx = findSpeakStop(buf.toString())
                if (stopIdx >= 0) {
                    speakBuf.append(buf.substring(0, stopIdx))
                } else {
                    speakBuf.append(buf.toString())
                }
                flushSpeak(force = true)
            }
            buf.clear()
        }

        private fun flushSpeak(force: Boolean) {
            val text = speakBuf.toString()
            if (text.isBlank()) return
            val splitAt = if (force) text.length else findSentenceBoundary(text)
            if (splitAt <= 0) return

            val chunk = sanitizeSpoken(text.substring(0, splitAt))
            speakBuf.delete(0, splitAt)
            if (chunk.isNotBlank()) {
                if (fullCaption.isNotEmpty()) fullCaption.append(' ')
                fullCaption.append(chunk)
                onLiveCaption(fullCaption.toString())
                onChunk(chunk)
            }
        }

        private fun findSentenceBoundary(s: String): Int {
            for (i in s.indices) {
                val c = s[i]
                if ((c == '.' || c == '!' || c == '?' || c == '\n') && i >= 12) {
                    return i + 1
                }
            }
            if (s.length >= 96) return s.lastIndexOf(' ', 88).takeIf { it >= 24 }?.plus(1) ?: -1
            return -1
        }

        private fun findSpeakStop(s: String): Int {
            val markers = listOf("</speak>", "<display>", "<tool_call>", "```")
            var best = -1
            val low = s.lowercase()
            for (m in markers) {
                val idx = low.indexOf(m)
                if (idx >= 0 && (best < 0 || idx < best)) best = idx
            }
            return best
        }

        private fun replaceBuf(newVal: String) {
            buf.clear()
            buf.append(newVal)
        }
    }

    companion object {
        private val gate = Mutex()
        private var nextRequestAt = 0L
        private suspend fun awaitRequestSlot() {
            val wait = gate.withLock {
                val now = android.os.SystemClock.elapsedRealtime()
                val at = maxOf(now, nextRequestAt)
                nextRequestAt = at + 1700L
                at - now
            }
            if (wait > 0) delay(wait)
        }

        private const val TAG = "NvidiaNimClient"
        private const val NIM_CHAT_URL = "/chat/completions"
        private const val DEFAULT_MODEL = "nvidia/nemotron-3.5-super-vl-120b-a12b"
        private const val MAX_TOOL_STEPS = 6
        private val JSON_MEDIA = "application/json; charset=utf-8".toMediaType()

        private val SYSTEM_PROMPT = """
            You are NEXA, a sharp, warm, and capable AI mobile companion developed by Saad Shareef.
            Keep spoken responses concise (1-3 natural sentences), clear, and friendly.
            When the user asks to perform a phone action (open app, Bluetooth, Wi-Fi, call, WhatsApp, alarm, timer, volume, flashlight, DND, screen tap) or a Windows PC action (pc_command), invoke the real tool FIRST before speaking.
            Report tool results accurately. Clock intents request alarms/timers; do not claim a saved alarm was verified. Settings panels and message drafts need the user's completion. Ask for missing or ambiguous times. Accessibility is optional; do not ask for it for alarms, timers or core voice actions. Never repeat an action after a partial failure without checking its result.
            Wrap your final spoken reply in <speak>...</speak> (no markdown or URLs inside <speak>) and put any rich details in <display>...</display>.
        """.trimIndent()

        fun extractSpeakAndDisplay(raw: String): Pair<String, String> {
            val noThink = raw.replace(Regex("<think>[\\s\\S]*?</think>", RegexOption.IGNORE_CASE), "").trim()
            val speakMatch = Regex("<speak>([\\s\\S]*?)(?:</speak>|<display>|$)", RegexOption.IGNORE_CASE).find(noThink)
            val displayMatch = Regex("<display>([\\s\\S]*?)(?:</display>|$)", RegexOption.IGNORE_CASE).find(noThink)

            val spokenRaw = speakMatch?.groupValues?.get(1)?.trim() ?: noThink
            val displayRaw = displayMatch?.groupValues?.get(1)?.trim()
                ?: noThink.replace(Regex("</?speak>", RegexOption.IGNORE_CASE), "").trim()

            return sanitizeSpoken(spokenRaw) to displayRaw
        }

        fun sanitizeSpoken(text: String): String {
            return text
                .replace(Regex("</?(?:speak|display|think|tool_call)>", RegexOption.IGNORE_CASE), " ")
                .replace(Regex("```[\\s\\S]*?```"), " ")
                .replace(Regex("https?://\\S+"), "the link on screen")
                .replace(Regex("[`*_~#>|]+"), "")
                .replace(Regex("\\s+"), " ")
                .trim()
        }
    }
}
