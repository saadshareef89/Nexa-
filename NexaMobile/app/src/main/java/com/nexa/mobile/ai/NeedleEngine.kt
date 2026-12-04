package com.nexa.mobile.ai

import android.content.Context
import com.nexa.mobile.core.NexaSettingsStore
import kotlinx.coroutines.*
import org.json.JSONObject
import java.io.File

/** Bundled Cactus Needle 3 on ARM; conservative local routes remain available on other ABIs. */
class NeedleEngine(private val context: Context) {
    data class NeedleOutput(val rawJson: String, val toolName: String?, val toolArgsJson: String?, val speakText: String?, val usedNativeModel: Boolean)
    private var handle=0L
    private val loaded=runCatching{System.loadLibrary("cactus_needle");true}.getOrDefault(false)
    private external fun nativeInit(modelPath:String,threads:Int,contextSize:Int):Long
    private external fun nativeGenerate(handle:Long,query:ByteArray,tools:ByteArray,maxTokens:Int):ByteArray?
    private external fun nativeRelease(handle:Long)
    suspend fun ensureInitialized():Boolean=withContext(Dispatchers.IO) {
        if(handle!=0L)return@withContext true
        if(!loaded)return@withContext false
        val file=File(context.filesDir,"models/needle3.cact")
        try {
            if(!file.exists() || file.length()<1_000_000) {
                file.parentFile?.mkdirs()
                val temporary=File(file.parentFile,"needle3.tmp")
                try {
                    context.assets.open("models/needle3.cact").use{input->temporary.outputStream().use{input.copyTo(it)}}
                    check(temporary.renameTo(file)){"Cannot install local model"}
                } finally {temporary.delete()}
            }
            val threads=if(NexaSettingsStore.get(context).current.lowPowerMode)1 else 2
            handle=nativeInit(file.absolutePath,threads,2048)
            handle!=0L
        } catch(e:CancellationException){throw e}
        catch(_:Throwable){false}
    }
    suspend fun routeWithGrammar(query:String):NeedleOutput=withContext(Dispatchers.IO) {
        LocalCommands.route(query)?.let{return@withContext parse(it,false)}
        if(ensureInitialized()) {
            val q = query.lowercase()
            val names = when {
                q.contains("timer") || q.contains("countdown") || q.contains("alarm") || q.contains("clock") -> setOf("set_timer", "set_alarm")
                q.contains("bright") || q.contains("display") || q.contains("dim") -> setOf("set_brightness")
                q.contains("volume") || q.contains("loud") || q.contains("mute") || q.contains("audio") -> setOf("set_volume")
                q.contains("light") || q.contains("torch") -> setOf("toggle_flashlight", "set_brightness")
                q.contains("bluetooth") -> setOf("toggle_bluetooth")
                q.contains("wifi") || q.contains("wi-fi") -> setOf("connect_wifi")
                q.contains("call") || q.contains("dial") -> setOf("call_contact")
                q.contains("whatsapp") || q.contains("message") -> setOf("send_whatsapp", "send_sms")
                q.contains("notification") -> setOf("read_notifications")
                q.contains("screen") -> setOf("get_screen_tree", "tap_text")
                q.contains("pc") || q.contains("computer") -> setOf("pc_command")
                else -> setOf("open_app", "get_device_status", "set_timer", "set_alarm")
            }
            val wrapped = ToolRegistry.toOpenAiToolsJson(names)
            val tools = org.json.JSONArray().apply { for (i in 0 until wrapped.length()) put(wrapped.getJSONObject(i).getJSONObject("function")) }.toString()
            val output=runCatching{nativeGenerate(handle,query.toByteArray(Charsets.UTF_8),tools.toByteArray(Charsets.UTF_8),256)?.toString(Charsets.UTF_8)}.getOrNull()
            if(!output.isNullOrBlank()) {
                val obj=runCatching{JSONObject(output)}.getOrNull()
                val calls=obj?.optJSONArray("function_calls") ?: obj?.optJSONArray("tool_calls")
                val validation=obj?.optJSONObject("validation")
                val ungrounded=validation?.optJSONArray("ungrounded")
                if(validation?.optBoolean("negation", false) == true || (ungrounded!=null && ungrounded.length()>0)) return@withContext reply("Please give the exact details for that action.",true)
                if(calls!=null && calls.length()>0 && (obj?.optDouble("confidence", 0.0) ?: 0.0)<0.7) return@withContext reply("I am not confident about that action. Please give a more specific command.",true)
                if(calls!=null && calls.length()==1) {
                    val call=calls.getJSONObject(0)
                    val fn=call.optJSONObject("function") ?: call
                    val name=fn.optString("name")
                    val args=fn.opt("arguments")
                    if(ToolRegistry.allTools.any{it.name==name}) {
                        val jsonArgs=if(args is JSONObject)args else runCatching{JSONObject(args?.toString() ?: "{}")}.getOrDefault(JSONObject())
                        return@withContext parse(JSONObject().put("tool",name).put("args",jsonArgs).toString(),true)
                    }
                }
                if(calls!=null && calls.length()>1)return@withContext reply("Please request one action at a time so I can confirm each result.",true)
                return@withContext reply("I could not match that to a supported local action. Try a specific request, or switch to Adaptive for cloud help.",true)
            }
        }
        reply("This phone is using the local command router. Try setting a timer, opening an app, volume, or flashlight. Broader requests need Adaptive/cloud mode.",false)
    }
    private fun reply(text:String,native:Boolean)=parse(JSONObject().put("speak",text).toString(),native)
    private fun parse(raw:String,native:Boolean):NeedleOutput {
        val obj=JSONObject(raw)
        val name=obj.optString("tool").takeIf{it.isNotBlank()}
        return NeedleOutput(raw,name,if(name!=null)obj.optJSONObject("args")?.toString() ?: "{}" else null,obj.optString("speak").takeIf{it.isNotBlank()},native)
    }
    fun release(){if(handle!=0L){nativeRelease(handle);handle=0L}}
}
