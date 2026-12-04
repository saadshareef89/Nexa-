package com.nexa.mobile.ai

import org.json.JSONObject

/** Conservative, cheap local routes. Unsupported/ambiguous requests go to the selected brain. */
object LocalCommands {
    private fun tool(name: String, vararg args: Pair<String, Any>): String {
        val obj = JSONObject(); args.forEach { obj.put(it.first, it.second) }
        return JSONObject().put("tool", name).put("args", obj).toString()
    }
    private fun reply(text: String) = JSONObject().put("speak", text).toString()
    fun route(text: String): String? {
        var q = text.lowercase().trim().trimEnd('.', '!', '?')
            .replace(Regex("^(?:hey (?:nexa|nexta)[, ]*|please )"), "")
        if (q.contains(Regex("\\b(?:and then|then|don't|do not|never|except)\\b"))) return null
        val words = mapOf("a" to 1, "an" to 1, "one" to 1, "two" to 2, "three" to 3, "four" to 4, "five" to 5, "six" to 6, "seven" to 7, "eight" to 8, "nine" to 9, "ten" to 10, "fifteen" to 15, "twenty" to 20, "thirty" to 30)
        q = q.replace(Regex("\\b(" + words.keys.joinToString("|") + ")(?= (?:seconds?|secs?|minutes?|mins?|hours?|hrs?)\\b)")) { words[it.value].toString() }
        if (q.contains("timer")) {
            if (Regex("\\b(?:cancel|delete|remove|stop|dismiss|explain|how|why|what|when|change|edit)\\b").containsMatchIn(q)) return null
            val times = Regex("\\b(\\d+)\\s*(hours?|hrs?|minutes?|mins?|seconds?|secs?)\\b").findAll(q).toList()
            if (times.isEmpty()) return reply("For how long should I set the timer? Try five minutes.")
            val total = times.sumOf { (it.groupValues[1].toLongOrNull() ?: 0L) * when { it.groupValues[2].startsWith("h") -> 3600; it.groupValues[2].startsWith("m") -> 60; else -> 1 } }
            if (total !in 1..86400) return reply("Choose a timer between one second and 24 hours.")
            return tool("set_timer", "seconds" to total.toInt())
        }
        q = q.replace(Regex("\\b(" + words.keys.filter { it != "a" && it != "an" }.joinToString("|") + ")(?= (?:am|pm)\\b)")) { words[it.value].toString() }
        if (q.contains("alarm")) {
            if (Regex("\\b(?:cancel|delete|remove|stop|dismiss|explain|how|why|what|when|change|edit)\\b").containsMatchIn(q)) return null
            if (q.contains(Regex("\\b(?:cancel|delete|tomorrow|every|weekday|monday|tuesday|wednesday|thursday|friday|saturday|sunday)\\b"))) return null
            val m = Regex("\\b(\\d{1,2})(?::(\\d{2}))?\\s*(am|pm)?\\b").find(q)
                ?: return reply("What time should the alarm be? For example, seven AM.")
            var h = m.groupValues[1].toInt(); val minute = m.groupValues[2].toIntOrNull() ?: 0
            val suffix = m.groupValues[3]
            if (minute !in 0..59 || h !in 0..23 || (suffix.isNotEmpty() && h !in 1..12)) return reply("That alarm time is invalid. Please give a valid time.")
            if (suffix.isEmpty() && h in 1..12) return reply("Do you mean $h:${minute.toString().padStart(2, '0')} AM or PM?")
            if (suffix.isNotEmpty()) h = h % 12 + if (suffix == "pm") 12 else 0
            return tool("set_alarm", "hour" to h, "minute" to minute)
        }
        if (Regex("^(?:what(?:'s| is) (?:my |the )?)?(?:battery(?: level| status)?|device status|phone status)(?: now)?$").matches(q)) return tool("get_device_status")
        if (q.contains("flashlight") || q.contains("torch")) {
            if (!Regex("^(?:(?:turn|switch) )?(?:(?:the )?(?:flashlight|torch)(?: (?:on|off))?|(?:on|off) (?:the )?(?:flashlight|torch))$").matches(q)) return null
            return tool("toggle_flashlight", "enable" to !Regex("\\boff\\b").containsMatchIn(q))
        }
        if (q == "mute" || q == "mute volume") return tool("set_volume", "level" to 0)
        if (q == "unmute" || q == "unmute volume") return tool("set_volume", "level" to 50)
        Regex("^(?:set |change )?(?:the )?(volume|brightness)(?: to)? (\\d{1,3})(?:%| percent)?$").find(q)?.let {
            val n = it.groupValues[2].toInt()
            if (n !in 0..100) return reply("Choose a percentage between zero and 100.")
            return tool(if (it.groupValues[1] == "volume") "set_volume" else "set_brightness", "level" to n)
        }
        Regex("^(?:search|look up) (?:on )?youtube (?:for )?(.+)$|^search (.+) on youtube$", RegexOption.IGNORE_CASE).matchEntire(text.trim())?.let {
            return tool("search_youtube", "query" to it.groupValues[1].ifBlank { it.groupValues[2] })
        }
        Regex("^(?:send (?:a )?whatsapp message to|whatsapp|message) (.+?)(?: on whatsapp)? (?:saying|that says) (.+)$", RegexOption.IGNORE_CASE).matchEntire(text.trim())?.let {
            if (text.contains("whatsapp", ignoreCase = true)) return tool("send_whatsapp", "recipient" to it.groupValues[1], "message" to it.groupValues[2])
        }
        Regex("^(?:open|launch) (.+)$").find(q)?.let { return tool("open_app", "app_name" to it.groupValues[1]) }
        if (q in listOf("wifi", "wi-fi", "wifi settings", "wi-fi settings")) return tool("connect_wifi")
        Regex("^(?:turn |switch )?bluetooth (on|off)$").find(q)?.let { return tool("toggle_bluetooth", "enable" to (it.groupValues[1] == "on")) }
        Regex("^(?:call|dial) (.+?)(?: (?:via|on|using) (sim|whatsapp))?$").find(q)?.let {
            return tool("call_contact", "target" to it.groupValues[1], "via" to it.groupValues[2].ifBlank { "ask" })
        }
        Regex("^connect bluetooth(?: to)? (.+)$").find(q)?.let { return tool("toggle_bluetooth", "device_name" to it.groupValues[1]) }
        if(q in listOf("read notifications", "read my notifications")) return tool("read_notifications")
        if(q in listOf("read screen", "read my screen", "what is on my screen")) return tool("get_screen_tree")
        if(q in listOf("skip ad", "skip the ad")) return tool("skip_youtube_ad")
        return null
    }
}
