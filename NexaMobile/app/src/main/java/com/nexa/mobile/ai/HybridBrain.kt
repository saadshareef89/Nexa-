package com.nexa.mobile.ai

import android.content.Context
import com.nexa.mobile.core.NexaBus
import com.nexa.mobile.core.NexaSettingsStore
import com.nexa.mobile.model.*
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import org.json.JSONObject

class HybridBrain(private val context: Context, private val voicePipeline: VoicePipeline? = null,
    private var toolExecutor: ToolExecutor = ToolRegistry.createDefaultExecutor(context)) {
    private val settings = NexaSettingsStore.get(context)
    private val nim = NvidiaNimClient(context)
    val needleEngine = NeedleEngine(context)
    private val mutex = Mutex()
    private var pendingAlarm: String? = null
    fun registerOnBus() { NexaBus.registerQueryHandler { processQuery(it) } }
    fun setToolExecutor(executor: ToolExecutor) { toolExecutor = executor }

    suspend fun processQuery(userQuery: String, speakResult: Boolean = true): ChatMessage = mutex.withLock {
        val cfg = settings.current
        NexaBus.updateSlimeState(SlimeState.THINKING)
        var effects = 0
        val tracked = object : ToolExecutor {
            override suspend fun executeTool(name: String, argsJson: String): ToolResult {
                currentCoroutineContext().ensureActive()
                effects++
                return toolExecutor.executeTool(name, argsJson)
            }
        }
        suspend fun local(raw: String): ChatMessage {
            val json = JSONObject(raw)
            val tool = json.optString("tool")
            val result = if (tool.isNotBlank()) tracked.executeTool(tool, json.optJSONObject("args")?.toString() ?: "{}") else null
            val text = result?.output ?: json.optString("speak", "Try a local command such as setting a timer.")
            NexaBus.aiStatus.value = "Local command router"
            NexaBus.updateLiveCaption(text)
            if (speakResult) voicePipeline?.speakChunk(text)
            return ChatMessage(role = "assistant", text = text, source = BrainSource.CACTUS_NEEDLE, cards = VisualCardParser.parse(result?.displayCardJson))
        }
        val clarification = pendingAlarm
        pendingAlarm = null
        if (clarification != null && userQuery.trim().lowercase() in listOf("am", "pm", "a.m.", "p.m.")) {
            LocalCommands.route(clarification + " " + userQuery.lowercase().replace(".", ""))?.let { return@withLock local(it) }
        }
        // Adaptive avoids a cloud round trip only when the local route is explicit.
        if (cfg.aiMode == AiMode.ADAPTIVE) LocalCommands.route(userQuery)?.let {
            if (JSONObject(it).optString("speak").contains("AM or PM")) pendingAlarm = userQuery
            return@withLock local(it)
        }
        if (cfg.aiMode != AiMode.LOCAL_ONLY) {
            if (cfg.nvidiaApiKey.isNotBlank() && nim.isNetworkAvailable()) {
                try {
                    var streamed = false
                    NexaBus.aiStatus.value = "NVIDIA · ${cfg.nvidiaModel}"
                    val locked = (context.getSystemService(Context.KEYGUARD_SERVICE) as android.app.KeyguardManager).isKeyguardLocked
                    val history = if (locked) emptyList() else NexaBus.messages.value
                    val result = nim.chatWithTools(cfg.nvidiaApiKey, cfg.nvidiaModel, userQuery, history, tracked,
                        onSpeakChunk = { if (speakResult) { streamed = true; voicePipeline?.speakChunk(it) } },
                        onLiveCaption = { NexaBus.updateLiveCaption(it) })
                    if (speakResult && !streamed) voicePipeline?.speakChunk(result.spokenText)
                    return@withLock ChatMessage(role = "assistant", text = result.displayText, source = BrainSource.NVIDIA_NIM, cards = result.cards)
                } catch (e: CancellationException) { throw e }
                catch (e: Exception) {
                    NexaBus.aiStatus.value = e.message ?: "Cloud unavailable"
                    // Never repeat an action after a partial cloud turn.
                    if (effects > 0 || cfg.aiMode == AiMode.NVIDIA_ONLY) {
                        val message = if (effects > 0) "The cloud connection stopped after tool execution. Check the result before retrying; I have not repeated any actions." else "NVIDIA unavailable: ${e.message}"
                        if (speakResult) voicePipeline?.speakChunk(message)
                        return@withLock ChatMessage(role = "assistant", text = message, source = BrainSource.SYSTEM)
                    }
                }
            } else if (cfg.aiMode == AiMode.NVIDIA_ONLY) {
                return@withLock ChatMessage(role = "assistant", text = "NVIDIA only mode needs an internet connection and a working API key. Check Settings.", source = BrainSource.SYSTEM)
            }
        }
        NexaBus.aiStatus.value = "Needle · processing locally…"
        val routed = needleEngine.routeWithGrammar(userQuery)
        NexaBus.aiStatus.value = if (routed.usedNativeModel) "Needle native model" else "Needle fallback · local command router"
        if (JSONObject(routed.rawJson).optString("speak").contains("AM or PM")) pendingAlarm = userQuery
        val response = local(routed.rawJson)
        NexaBus.aiStatus.value = if (routed.usedNativeModel) "Needle native model" else "Needle fallback · local command router"
        response
    }
    fun release() = needleEngine.release()
}
