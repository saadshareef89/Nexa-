package com.nexa.mobile.core

import android.content.Context
import android.content.SharedPreferences
import com.nexa.mobile.model.CallDefault
import com.nexa.mobile.model.AiMode
import com.nexa.mobile.model.NexaSettings
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

class NexaSettingsStore private constructor(context: Context) {
    private val prefs: SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    private val _settings = MutableStateFlow(loadFromPrefs())
    val settings: StateFlow<NexaSettings> = _settings.asStateFlow()

    val current: NexaSettings
        get() = _settings.value

    private fun loadFromPrefs(): NexaSettings {
        val callDefaultName = prefs.getString(KEY_CALL_DEFAULT, CallDefault.ASK.name) ?: CallDefault.ASK.name
        val callDefault = runCatching { CallDefault.valueOf(callDefaultName) }.getOrDefault(CallDefault.ASK)
        return NexaSettings(
            nvidiaApiKey = prefs.getString(KEY_NVIDIA_API_KEY, "") ?: "",
            nvidiaModel = prefs.getString(KEY_NVIDIA_MODEL, DEFAULT_MODEL) ?: DEFAULT_MODEL,
            pcGatewayUrl = prefs.getString(KEY_PC_GATEWAY_URL, "") ?: "",
            autoConnectPc = prefs.getBoolean(KEY_AUTO_CONNECT_PC, true),
            callDefault = callDefault,
            miniSlimeVisible = prefs.getBoolean(KEY_MINI_SLIME_VISIBLE, true),
            wakeWordEnabled = prefs.getBoolean(KEY_WAKE_WORD_ENABLED, true),
            aiMode = runCatching { AiMode.valueOf(prefs.getString("ai_mode", "ADAPTIVE")!!) }.getOrDefault(AiMode.ADAPTIVE),
            lowPowerMode = prefs.getBoolean("low_power", true),
            slimeScale = prefs.getFloat("slime_scale", 1f).coerceIn(0.75f, 1.4f),
            slimeX = prefs.getFloat("slime_x", 1f).coerceIn(0f, 1f),
            slimeY = prefs.getFloat("slime_y", 0.45f).coerceIn(0f, 1f),
            pcBridgeToken = prefs.getString("pc_token", "").orEmpty(),
            advancedAccessibility = prefs.getBoolean("advanced_accessibility", false),
            speechLanguage = prefs.getString("speech_language", "en-US").orEmpty(),
            ttsVoice = prefs.getString("tts_voice", "en-US-AvaNeural").orEmpty()
        )
    }

    fun update(transform: (NexaSettings) -> NexaSettings) {
        val updated = transform(_settings.value)
        _settings.value = updated
        prefs.edit()
            .putString(KEY_NVIDIA_API_KEY, updated.nvidiaApiKey.trim())
            .putString(KEY_NVIDIA_MODEL, updated.nvidiaModel.trim().ifEmpty { DEFAULT_MODEL })
            .putString(KEY_PC_GATEWAY_URL, updated.pcGatewayUrl.trim())
            .putBoolean(KEY_AUTO_CONNECT_PC, updated.autoConnectPc)
            .putString(KEY_CALL_DEFAULT, updated.callDefault.name)
            .putBoolean(KEY_MINI_SLIME_VISIBLE, updated.miniSlimeVisible)
            .putBoolean(KEY_WAKE_WORD_ENABLED, updated.wakeWordEnabled)
            .putString("ai_mode", updated.aiMode.name)
            .putBoolean("low_power", updated.lowPowerMode)
            .putFloat("slime_scale", updated.slimeScale)
            .putFloat("slime_x", updated.slimeX)
            .putFloat("slime_y", updated.slimeY)
            .putString("pc_token", updated.pcBridgeToken)
            .putBoolean("advanced_accessibility", updated.advancedAccessibility)
            .putString("speech_language", updated.speechLanguage)
            .putString("tts_voice", updated.ttsVoice)
            .apply()
    }

    companion object {
        const val PREFS_NAME = "nexa_mobile_prefs"
        const val KEY_NVIDIA_API_KEY = "nvidia_api_key"
        const val KEY_NVIDIA_MODEL = "nvidia_model"
        const val KEY_PC_GATEWAY_URL = "pc_gateway_url"
        const val KEY_AUTO_CONNECT_PC = "auto_connect_pc"
        const val KEY_CALL_DEFAULT = "call_default"
        const val KEY_MINI_SLIME_VISIBLE = "mini_slime_visible"
        const val KEY_WAKE_WORD_ENABLED = "wake_word_enabled"
        const val DEFAULT_MODEL = "nvidia/nemotron-3.5-super-vl-120b-a12b"

        @Volatile
        private var instance: NexaSettingsStore? = null

        fun get(context: Context): NexaSettingsStore {
            return instance ?: synchronized(this) {
                instance ?: NexaSettingsStore(context).also { instance = it }
            }
        }
    }
}
