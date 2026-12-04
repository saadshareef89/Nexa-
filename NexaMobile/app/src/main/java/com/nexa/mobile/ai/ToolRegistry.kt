package com.nexa.mobile.ai

import android.content.Context
import com.nexa.mobile.model.ToolResult
import com.nexa.mobile.tools.DeviceTools
import org.json.JSONArray
import org.json.JSONObject

/**
 * Unified tool schema registry & dispatcher shared between NvidiaNimClient (cloud)
 * and NeedleEngine (on-device grammar-constrained tool routing).
 */
interface ToolExecutor {
    suspend fun executeTool(name: String, argsJson: String): ToolResult
}

data class NexaToolSpec(
    val name: String,
    val description: String,
    val parameters: Map<String, Pair<String, String>>, // paramName -> (type, description)
    val required: List<String> = emptyList()
)

object ToolRegistry {

    val allTools: List<NexaToolSpec> = listOf(
        NexaToolSpec(
            name = "open_app",
            description = "Open an installed Android app by name or package.",
            parameters = mapOf("app_name" to ("string" to "App name e.g. WhatsApp, YouTube, Chrome, Settings")),
            required = listOf("app_name")
        ),
        NexaToolSpec(
            name = "toggle_bluetooth",
            description = "Turn Bluetooth on/off or connect to a paired device by name.",
            parameters = mapOf(
                "enable" to ("boolean" to "True to enable, false to disable"),
                "device_name" to ("string" to "Optional paired Bluetooth device name to connect")
            )
        ),
        NexaToolSpec(
            name = "connect_wifi",
            description = "Open Wi-Fi settings/panel or suggest a Wi-Fi network connection.",
            parameters = mapOf(
                "ssid" to ("string" to "Optional Wi-Fi SSID"),
                "password" to ("string" to "Optional Wi-Fi password")
            )
        ),
        NexaToolSpec(
            name = "call_contact",
            description = "Call a contact or phone number via SIM or WhatsApp.",
            parameters = mapOf(
                "target" to ("string" to "Contact name or phone number"),
                "via" to ("string" to "sim, whatsapp, or ask")
            ),
            required = listOf("target")
        ),
        NexaToolSpec(
            name = "search_youtube",
            description = "Open YouTube search results for a query.",
            parameters = mapOf("query" to ("string" to "Search terms")),
            required = listOf("query")
        ),
        NexaToolSpec(
            name = "send_whatsapp",
            description = "Prepare a WhatsApp message for the user to review and send.",
            parameters = mapOf(
                "recipient" to ("string" to "Contact name or phone number"),
                "message" to ("string" to "Message text to send")
            ),
            required = listOf("recipient", "message")
        ),
        NexaToolSpec(
            name = "set_alarm",
            description = "Set an alarm for a specific hour and minute.",
            parameters = mapOf(
                "hour" to ("integer" to "Hour in 24h format (0-23)"),
                "minute" to ("integer" to "Minute (0-59)"),
                "label" to ("string" to "Optional alarm label")
            ),
            required = listOf("hour", "minute")
        ),
        NexaToolSpec(
            name = "set_timer",
            description = "Set a countdown timer in seconds.",
            parameters = mapOf(
                "seconds" to ("integer" to "Duration in seconds"),
                "label" to ("string" to "Optional timer label")
            ),
            required = listOf("seconds")
        ),
        NexaToolSpec(
            name = "set_volume",
            description = "Set device volume percentage (0-100) for media, ring, or alarm.",
            parameters = mapOf(
                "level" to ("integer" to "Volume percentage 0-100"),
                "stream" to ("string" to "media, ring, or alarm")
            ),
            required = listOf("level")
        ),
        NexaToolSpec(
            name = "set_brightness",
            description = "Set screen brightness percentage (0-100).",
            parameters = mapOf("level" to ("integer" to "Brightness percentage 0-100")),
            required = listOf("level")
        ),
        NexaToolSpec(
            name = "toggle_flashlight",
            description = "Turn the phone flashlight/torch on or off.",
            parameters = mapOf("enable" to ("boolean" to "True for on, false for off")),
            required = listOf("enable")
        ),
        NexaToolSpec(
            name = "toggle_dnd",
            description = "Enable or disable Do Not Disturb mode.",
            parameters = mapOf("enable" to ("boolean" to "True to enable DND, false to disable")),
            required = listOf("enable")
        ),
        NexaToolSpec(
            name = "get_device_status",
            description = "Get battery level, charging state, Wi-Fi, Bluetooth, and volume status.",
            parameters = emptyMap()
        ),
        NexaToolSpec(
            name = "send_sms",
            description = "Prepare an SMS draft for the user to review and send.",
            parameters = mapOf(
                "recipient" to ("string" to "Phone number or contact name"),
                "message" to ("string" to "SMS body")
            ),
            required = listOf("recipient", "message")
        ),
        NexaToolSpec(
            name = "read_notifications",
            description = "Read recent active notifications.",
            parameters = emptyMap()
        ),
        NexaToolSpec(
            name = "get_screen_tree",
            description = "Inspect the current Android screen UI node tree via AccessibilityService.",
            parameters = emptyMap()
        ),
        NexaToolSpec(
            name = "tap_text",
            description = "Tap a UI element on screen matching the given text.",
            parameters = mapOf("text" to ("string" to "Visible text or content description to tap")),
            required = listOf("text")
        ),
        NexaToolSpec(
            name = "skip_youtube_ad",
            description = "Skip a playing YouTube ad if Skip button is visible.",
            parameters = emptyMap()
        ),
        NexaToolSpec(
            name = "pc_command",
            description = "Forward a command to the user's Windows PC via Cloudflare PC Gateway (e.g. open Chrome, what is on my PC, run PC task).",
            parameters = mapOf("command" to ("string" to "Natural language command for the PC")),
            required = listOf("command")
        ),
        NexaToolSpec(
            name = "show_visual_card",
            description = "Display a floating visual card on the left or right of Nexa (vs compare, research/stock card, image card, or caption).",
            parameters = mapOf(
                "type" to ("string" to "vs, research, image, or caption"),
                "title" to ("string" to "Card title"),
                "data_json" to ("string" to "JSON object with card fields")
            ),
            required = listOf("type", "title")
        )
    )

    fun toOpenAiToolsJson(names: Set<String>? = null): JSONArray {
        val arr = JSONArray()
        for (tool in allTools) {
            if (names != null && tool.name !in names) continue
            val props = JSONObject()
            for ((pName, pMeta) in tool.parameters) {
                props.put(
                    pName,
                    JSONObject()
                        .put("type", pMeta.first)
                        .put("description", pMeta.second)
                )
            }
            val paramsObj = JSONObject()
                .put("type", "object")
                .put("properties", props)
            if (tool.required.isNotEmpty()) {
                paramsObj.put("required", JSONArray(tool.required))
            }
            val fnObj = JSONObject()
                .put("name", tool.name)
                .put("description", tool.description)
                .put("parameters", paramsObj)
            arr.put(
                JSONObject()
                    .put("type", "function")
                    .put("function", fnObj)
            )
        }
        return arr
    }

    fun createDefaultExecutor(context: Context): ToolExecutor {
        val deviceTools = DeviceTools(context.applicationContext)
        return object : ToolExecutor {
            override suspend fun executeTool(name: String, argsJson: String): ToolResult {
                val spec = allTools.firstOrNull { it.name == name } ?: return ToolResult(false, "Unknown tool: $name")
                val args = runCatching { JSONObject(argsJson) }.getOrElse { return ToolResult(false, "Invalid tool arguments") }
                for (key in spec.required) if (!args.has(key) || args.isNull(key)) return ToolResult(false, "Missing required argument: $key")
                for ((key, meta) in spec.parameters) if (args.has(key) && !args.isNull(key)) {
                    val value = args.get(key)
                    val valid = when(meta.first) {
                        "integer" -> value is Number && value.toDouble() == value.toLong().toDouble()
                        "boolean" -> value is Boolean
                        "string" -> value is String
                        else -> true
                    }
                    if(!valid) return ToolResult(false, "Invalid $key: expected ${meta.first}")
                }
                if (name == "show_visual_card") {
                    val obj = runCatching { JSONObject(argsJson) }.getOrDefault(JSONObject())
                    val dataStr = obj.optString("data_json", "")
                    val cardJson = if (dataStr.isNotBlank()) dataStr else obj.toString()
                    return ToolResult(success = true, output = "Visual card displayed.", displayCardJson = cardJson)
                }
                return deviceTools.executeTool(name, argsJson)
            }
        }
    }
}
