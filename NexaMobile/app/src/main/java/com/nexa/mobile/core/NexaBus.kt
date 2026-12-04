package com.nexa.mobile.core

import com.nexa.mobile.model.BrainSource
import com.nexa.mobile.model.ChatMessage
import com.nexa.mobile.model.GatewayStatus
import com.nexa.mobile.model.SlimeState
import com.nexa.mobile.model.VisualCard
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

/**
 * Shared in-process bus connecting MainActivity, FloatingSlimeService,
 * WakeWordService, HybridBrain, DeviceTools, and CloudflareBridgeClient.
 */
object NexaBus {
    val playbackCaption = kotlinx.coroutines.flow.MutableStateFlow("")
    val voiceStatus = MutableStateFlow("Voice service stopped")
    val wakeStatus = MutableStateFlow("Wake word stopped")
    val ttsStatus = MutableStateFlow("Ready")
    val aiStatus = MutableStateFlow("Ready")
    val audioLevel = MutableStateFlow(0f)
    val summonEvents = MutableSharedFlow<Unit>(extraBufferCapacity = 1)
    val speechTestEvents = MutableSharedFlow<Unit>(extraBufferCapacity = 1)
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    private val _messages = MutableStateFlow<List<ChatMessage>>(emptyList())
    val messages: StateFlow<List<ChatMessage>> = _messages.asStateFlow()

    private val _activeCards = MutableStateFlow<List<VisualCard>>(emptyList())
    val activeCards: StateFlow<List<VisualCard>> = _activeCards.asStateFlow()

    private val _gatewayStatus = MutableStateFlow(GatewayStatus.DISABLED)
    val gatewayStatus: StateFlow<GatewayStatus> = _gatewayStatus.asStateFlow()

    private val _gatewayStatusDetail = MutableStateFlow("Not configured")
    val gatewayStatusDetail: StateFlow<String> = _gatewayStatusDetail.asStateFlow()

    private val _slimeState = MutableStateFlow(SlimeState.IDLE)
    val slimeState: StateFlow<SlimeState> = _slimeState.asStateFlow()

    private val _liveCaption = MutableStateFlow("")
    val liveCaption: StateFlow<String> = _liveCaption.asStateFlow()

    private val _reconnectEvents = MutableSharedFlow<Unit>(extraBufferCapacity = 4)
    val reconnectEvents: SharedFlow<Unit> = _reconnectEvents.asSharedFlow()

    private val _micTriggerEvents = MutableSharedFlow<Unit>(extraBufferCapacity = 4)
    val micTriggerEvents: SharedFlow<Unit> = _micTriggerEvents.asSharedFlow()

    private val queryBusy = java.util.concurrent.atomic.AtomicBoolean(false)
    @Volatile
    private var queryHandler: (suspend (String) -> ChatMessage)? = null

    fun registerQueryHandler(handler: suspend (String) -> ChatMessage) {
        queryHandler = handler
    }

    fun addMessage(message: ChatMessage) {
        _messages.value = (_messages.value + message).takeLast(120)
        if (message.cards.isNotEmpty()) {
            showCards(message.cards)
        }
    }

    fun clearHistory() {
        _messages.value = emptyList()
    }

    fun showCards(cards: List<VisualCard>) {
        if (cards.isEmpty()) return
        val existing = _activeCards.value.toMutableList()
        for (card in cards) {
            existing.removeAll { it.id == card.id }
            existing.add(card)
        }
        _activeCards.value = existing.takeLast(6)
    }

    fun dismissCard(cardId: String) {
        _activeCards.value = _activeCards.value.filterNot { it.id == cardId }
    }

    fun clearCards() {
        _activeCards.value = emptyList()
    }

    fun updateGatewayStatus(status: GatewayStatus, detail: String = status.label) {
        _gatewayStatus.value = status
        _gatewayStatusDetail.value = detail
    }

    fun updateSlimeState(state: SlimeState) {
        _slimeState.value = state
    }

    fun updateLiveCaption(text: String) {
        _liveCaption.value = text
    }

    fun requestPcReconnect() {
        _reconnectEvents.tryEmit(Unit)
    }

    fun triggerVoiceCapture() {
        _micTriggerEvents.tryEmit(Unit)
    }

    fun submitUserQuery(query: String) {
        val trimmed = query.trim()
        if (trimmed.isEmpty()) return
        if (!queryBusy.compareAndSet(false,true)) {
            updateLiveCaption("Finish the current request or stop speech before sending another.")
            return
        }
        addMessage(ChatMessage(role = "user", text = trimmed, source = BrainSource.SYSTEM))
        _slimeState.value = SlimeState.THINKING

        scope.launch {
            val handler = queryHandler
            if (handler == null) {
                addMessage(
                    ChatMessage(
                        role = "assistant",
                        text = "Nexa AI brain is initializing. Please try again in a moment.",
                        source = BrainSource.SYSTEM
                    )
                )
                _slimeState.value = SlimeState.IDLE
                queryBusy.set(false)
                return@launch
            }
            try {
                val reply = handler(trimmed)
                addMessage(reply)
            } catch (t: Throwable) {
                addMessage(
                    ChatMessage(
                        role = "assistant",
                        text = "Error: ${t.message ?: "Unknown failure"}",
                        source = BrainSource.SYSTEM
                    )
                )
            } finally {
                queryBusy.set(false)
                if (_slimeState.value == SlimeState.THINKING) {
                    _slimeState.value = SlimeState.IDLE
                }
            }
        }
    }
}
