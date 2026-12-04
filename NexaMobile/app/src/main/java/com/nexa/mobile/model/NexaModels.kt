package com.nexa.mobile.model

import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID

enum class BrainSource(val label: String) {
    NVIDIA_NIM("NVIDIA Cloud"),
    CACTUS_NEEDLE("Needle / Local"),
    PC_GATEWAY("PC Gateway"),
    SYSTEM("System")
}

enum class AiMode(val label: String) {
    ADAPTIVE("Adaptive"), NVIDIA_ONLY("NVIDIA only"), LOCAL_ONLY("Needle / local only")
}

enum class CallDefault(val label: String) {
    ASK("Always Ask"),
    SIM("SIM Phone"),
    WHATSAPP("WhatsApp")
}

enum class GatewayStatus(val label: String) {
    CONNECTED("Connected"),
    CONNECTING("Connecting..."),
    RETRY_1M("Retrying (1m)"),
    BACKOFF_30M("Paused (30m backoff)"),
    OFFLINE("Offline"),
    DISABLED("Not Configured")
}

enum class SlimeState {
    IDLE,
    LISTENING,
    THINKING,
    SPEAKING,
    OFFLINE
}

enum class CardSide {
    LEFT,
    RIGHT
}

data class ToolResult(
    val success: Boolean,
    val output: String,
    val displayCardJson: String? = null
)

sealed class VisualCard {
    abstract val id: String
    abstract val title: String
    abstract val side: CardSide

    data class CaptionCard(
        override val id: String = UUID.randomUUID().toString(),
        override val title: String,
        val subtitle: String,
        override val side: CardSide = CardSide.LEFT
    ) : VisualCard()

    data class VsCompareCard(
        override val id: String = UUID.randomUUID().toString(),
        override val title: String,
        val leftTitle: String,
        val leftPoints: List<String>,
        val rightTitle: String,
        val rightPoints: List<String>,
        val verdict: String = "",
        override val side: CardSide = CardSide.RIGHT
    ) : VisualCard()

    data class ResearchCard(
        override val id: String = UUID.randomUUID().toString(),
        override val title: String,
        val tickerOrTag: String,
        val metric: String,
        val delta: String = "",
        val summary: String = "",
        val bullets: List<String> = emptyList(),
        override val side: CardSide = CardSide.RIGHT
    ) : VisualCard()

    data class ImageCard(
        override val id: String = UUID.randomUUID().toString(),
        override val title: String,
        val imageUrl: String,
        val caption: String = "",
        override val side: CardSide = CardSide.LEFT
    ) : VisualCard()
}

data class ChatMessage(
    val id: String = UUID.randomUUID().toString(),
    val role: String, // "user" | "assistant" | "system"
    val text: String,
    val timestamp: Long = System.currentTimeMillis(),
    val source: BrainSource = BrainSource.NVIDIA_NIM,
    val cards: List<VisualCard> = emptyList()
)

data class NexaSettings(
    val nvidiaApiKey: String = "",
    val nvidiaModel: String = "nvidia/nemotron-3.5-super-vl-120b-a12b",
    val pcGatewayUrl: String = "",
    val autoConnectPc: Boolean = true,
    val callDefault: CallDefault = CallDefault.ASK,
    val miniSlimeVisible: Boolean = true,
    val wakeWordEnabled: Boolean = true,
    val aiMode: AiMode = AiMode.ADAPTIVE,
    val lowPowerMode: Boolean = true,
    val slimeScale: Float = 1f,
    val slimeX: Float = 1f,
    val slimeY: Float = 0.45f,
    val pcBridgeToken: String = "",
    val advancedAccessibility: Boolean = false,
    val speechLanguage: String = "en-US",
    val ttsVoice: String = "en-US-AvaNeural"
)

object VisualCardParser {
    fun parse(json: String?): List<VisualCard> {
        if (json.isNullOrBlank()) return emptyList()
        return runCatching {
            val trimmed = json.trim()
            if (trimmed.startsWith("[")) {
                val arr = JSONArray(trimmed)
                (0 until arr.length()).mapNotNull { parseSingle(arr.getJSONObject(it)) }
            } else {
                listOfNotNull(parseSingle(JSONObject(trimmed)))
            }
        }.getOrDefault(emptyList())
    }

    private fun parseSingle(obj: JSONObject): VisualCard? {
        val type = obj.optString("type", "caption").lowercase()
        val side = if (obj.optString("side", "").equals("left", ignoreCase = true)) {
            CardSide.LEFT
        } else if (obj.optString("side", "").equals("right", ignoreCase = true)) {
            CardSide.RIGHT
        } else {
            null
        }
        return when (type) {
            "vs", "compare", "vs_compare" -> VisualCard.VsCompareCard(
                title = obj.optString("title", "Comparison"),
                leftTitle = obj.optString("leftTitle", "Option A"),
                leftPoints = obj.optJSONArray("leftPoints").toStringList(),
                rightTitle = obj.optString("rightTitle", "Option B"),
                rightPoints = obj.optJSONArray("rightPoints").toStringList(),
                verdict = obj.optString("verdict", ""),
                side = side ?: CardSide.RIGHT
            )
            "research", "stock", "ticker" -> VisualCard.ResearchCard(
                title = obj.optString("title", "Research"),
                tickerOrTag = obj.optString("ticker", obj.optString("tag", "INFO")),
                metric = obj.optString("metric", ""),
                delta = obj.optString("delta", ""),
                summary = obj.optString("summary", ""),
                bullets = obj.optJSONArray("bullets").toStringList(),
                side = side ?: CardSide.RIGHT
            )
            "image", "img" -> VisualCard.ImageCard(
                title = obj.optString("title", "Image"),
                imageUrl = obj.optString("imageUrl", obj.optString("url", "")),
                caption = obj.optString("caption", ""),
                side = side ?: CardSide.LEFT
            )
            else -> VisualCard.CaptionCard(
                title = obj.optString("title", "Nexa"),
                subtitle = obj.optString("subtitle", obj.optString("text", "")),
                side = side ?: CardSide.LEFT
            )
        }
    }

    private fun JSONArray?.toStringList(): List<String> {
        if (this == null) return emptyList()
        return (0 until length()).mapNotNull { optString(it).takeIf { s -> s.isNotBlank() } }
    }
}
