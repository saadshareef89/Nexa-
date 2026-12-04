package com.nexa.mobile.network

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import com.nexa.mobile.core.NexaBus
import com.nexa.mobile.core.NexaSettingsStore
import com.nexa.mobile.model.BrainSource
import com.nexa.mobile.model.ChatMessage
import com.nexa.mobile.model.GatewayStatus
import com.nexa.mobile.model.ToolResult
import com.nexa.mobile.tools.DeviceTools
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withTimeoutOrNull
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.Response
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import org.json.JSONObject
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

class CloudflareBridgeClient private constructor(private val context: Context) {

    private val appContext = context.applicationContext
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val settingsStore = NexaSettingsStore.get(appContext)

    private val okHttpClient = OkHttpClient.Builder()
        .connectTimeout(12, TimeUnit.SECONDS)
        .readTimeout(0, TimeUnit.MILLISECONDS)
        .pingInterval(25, TimeUnit.SECONDS)
        .build()

    @Volatile
    private var webSocket: WebSocket? = null

    @Volatile
    private var isConnectedFlag = false

    @Volatile
    private var currentUrl: String = ""
    private var currentToken: String = ""

    private var connectionLoopJob: Job? = null
    private var heartbeatJob: Job? = null
    private val manualReconnectSignal = AtomicBoolean(false)
    private val started = AtomicBoolean(false)

    private val pendingCommands = ConcurrentHashMap<String, CompletableDeferred<ToolResult>>()

    fun start() {
        if (!started.compareAndSet(false, true)) return

        scope.launch {
            NexaBus.reconnectEvents.collect {
                reconnectNow()
            }
        }

        scope.launch {
            settingsStore.settings.collectLatest { settings ->
                val normalized = normalizeWsUrl(settings.pcGatewayUrl)
                if (normalized.isBlank()) {
                    disconnectInternal()
                    NexaBus.updateGatewayStatus(GatewayStatus.DISABLED, "Not configured")
                } else if (!settings.autoConnectPc) {
                    disconnectInternal()
                    NexaBus.updateGatewayStatus(GatewayStatus.OFFLINE, "Auto-connect disabled")
                } else if (normalized != currentUrl || settings.pcBridgeToken != currentToken || (!isConnectedFlag && connectionLoopJob?.isActive != true)) {
                    currentUrl = normalized
                    currentToken = settings.pcBridgeToken
                    restartConnectionLoop()
                }
            }
        }
    }

    fun reconnectNow() {
        manualReconnectSignal.set(true)
        val url = normalizeWsUrl(settingsStore.current.pcGatewayUrl)
        if (url.isBlank()) {
            NexaBus.updateGatewayStatus(GatewayStatus.DISABLED, "Not configured")
            return
        }
        currentUrl = url
        restartConnectionLoop()
    }

    fun isConnected(): Boolean = isConnectedFlag && webSocket != null

    suspend fun sendCommand(commandText: String, timeoutMs: Long = 45_000L): ToolResult {
        val ws = webSocket
        if (!isConnectedFlag || ws == null) {
            return ToolResult(
                success = false,
                output = "PC Gateway is not connected (${NexaBus.gatewayStatusDetail.value})."
            )
        }
        val reqId = "req-${UUID.randomUUID().toString().take(8)}"
        val deferred = CompletableDeferred<ToolResult>()
        pendingCommands[reqId] = deferred

        val payload = JSONObject().apply {
            put("type", "command")
            put("id", reqId)
            put("text", commandText)
            put("context", JSONObject().apply {
                put("source", "mobile")
            })
        }

        val sent = ws.send(payload.toString())
        if (!sent) {
            pendingCommands.remove(reqId)
            return ToolResult(success = false, output = "Failed to send command to PC Gateway.")
        }

        val result = withTimeoutOrNull(timeoutMs) { deferred.await() }
        pendingCommands.remove(reqId)
        return result ?: ToolResult(
            success = false,
            output = "Timed out waiting for PC Gateway response."
        )
    }

    private fun restartConnectionLoop() {
        connectionLoopJob?.cancel()
        disconnectInternal()

        val url = currentUrl
        if (url.isBlank()) {
            NexaBus.updateGatewayStatus(GatewayStatus.DISABLED, "Not configured")
            return
        }

        connectionLoopJob = scope.launch {
            var consecutiveFailures = 0

            while (isActive) {
                val settings = settingsStore.current
                val targetUrl = normalizeWsUrl(settings.pcGatewayUrl)
                if (targetUrl.isBlank()) {
                    NexaBus.updateGatewayStatus(GatewayStatus.DISABLED, "Not configured")
                    break
                }
                if (!settings.autoConnectPc && !manualReconnectSignal.getAndSet(false)) {
                    NexaBus.updateGatewayStatus(GatewayStatus.OFFLINE, "Auto-connect disabled")
                    break
                }
                manualReconnectSignal.set(false)

                if (!isNetworkAvailable()) {
                    NexaBus.updateGatewayStatus(GatewayStatus.BACKOFF_30M, "Device offline — retrying in 30m")
                    delayInterruptible(BACKOFF_30M_MS)
                    continue
                }

                NexaBus.updateGatewayStatus(GatewayStatus.CONNECTING, "Connecting to PC Gateway...")
                val outcome = connectAndAwaitDisconnect(targetUrl)

                if (outcome.wasConnected) {
                    consecutiveFailures = 0
                } else {
                    consecutiveFailures++
                }

                if (!settingsStore.current.autoConnectPc) {
                    NexaBus.updateGatewayStatus(GatewayStatus.OFFLINE, "Disconnected")
                    break
                }

                if (consecutiveFailures <= 1) {
                    NexaBus.updateGatewayStatus(
                        GatewayStatus.RETRY_1M,
                        "No response — retrying in 1m"
                    )
                    delayInterruptible(RETRY_1M_MS)
                } else {
                    NexaBus.updateGatewayStatus(
                        GatewayStatus.BACKOFF_30M,
                        "PC offline — paused for 30m"
                    )
                    consecutiveFailures = 0
                    delayInterruptible(BACKOFF_30M_MS)
                }
            }
        }
    }

    private data class SessionOutcome(val wasConnected: Boolean)

    private suspend fun connectAndAwaitDisconnect(wsUrl: String): SessionOutcome {
        val sessionJob = kotlinx.coroutines.currentCoroutineContext()[Job]
        val closedSignal = CompletableDeferred<Boolean>()
        var opened = false

        val request = try {
            Request.Builder().url(wsUrl).build()
        } catch (t: Throwable) {
            NexaBus.updateGatewayStatus(GatewayStatus.OFFLINE, "Invalid Gateway URL")
            return SessionOutcome(wasConnected = false)
        }

        val listener = object : WebSocketListener() {
            override fun onOpen(ws: WebSocket, response: Response) {
                if(sessionJob?.isActive != true) { ws.cancel(); return }
                isConnectedFlag = false
                webSocket = ws
                NexaBus.updateGatewayStatus(GatewayStatus.CONNECTING, "Authenticating with PC…")
                ws.send(
                    JSONObject().apply {
                        put("type", "hello")
                        put("device", "android")
                        put("token", settingsStore.current.pcBridgeToken)
                    }.toString()
                )
            }

            override fun onMessage(ws: WebSocket, text: String) {
                handleIncomingMessage(ws, text)
                if(isConnectedFlag) opened = true
            }

            override fun onClosing(ws: WebSocket, code: Int, reason: String) {
                ws.close(1000, null)
            }

            override fun onClosed(ws: WebSocket, code: Int, reason: String) {
                cleanupSocket(ws)
                closedSignal.complete(opened)
            }

            override fun onFailure(ws: WebSocket, t: Throwable, response: Response?) {
                cleanupSocket(ws)
                closedSignal.complete(opened)
            }
        }

        val ws = okHttpClient.newWebSocket(request, listener)
        webSocket = ws

        val handshakeTimeout = scope.launch { delay(10_000); if(webSocket === ws && !isConnectedFlag) ws.cancel() }
        return try {
            SessionOutcome(wasConnected = closedSignal.await())
        } finally { handshakeTimeout.cancel(); ws.cancel(); cleanupSocket(ws) }
    }

    private fun startHeartbeat(ws: WebSocket) {
        heartbeatJob?.cancel()
        heartbeatJob = scope.launch {
            while (isActive && isConnectedFlag && webSocket === ws) {
                delay(HEARTBEAT_INTERVAL_MS)
                if (!isConnectedFlag || webSocket !== ws) break
                val ping = JSONObject().apply {
                    put("type", "ping")
                    put("id", "ping-${System.currentTimeMillis()}")
                    put("ts", System.currentTimeMillis())
                }
                ws.send(ping.toString())
            }
        }
    }

    private fun handleIncomingMessage(ws: WebSocket, raw: String) {
        if(webSocket !== ws) return
        val obj = runCatching { JSONObject(raw) }.getOrNull() ?: return
        if(!isConnectedFlag && obj.optString("type") != "hello_ack") return
        when (obj.optString("type")) {
            "hello_ack" -> {
                if(!obj.optBoolean("ok", false)) {
                    NexaBus.updateGatewayStatus(GatewayStatus.OFFLINE, "Pairing rejected. Check the PC token.")
                    ws.close(4001, "Unauthorized"); return
                }
                isConnectedFlag=true
                startHeartbeat(ws)
                val assistant = obj.optString("assistant", "Nexa PC")
                NexaBus.updateGatewayStatus(GatewayStatus.CONNECTED, "Connected ($assistant)")
            }
            "pong" -> {
                val pcStatus = obj.optString("pc_status", "ready")
                NexaBus.updateGatewayStatus(GatewayStatus.CONNECTED, "Connected ($pcStatus)")
            }
            "status" -> {
                val detail = obj.optString("detail", "")
                if (detail.isNotBlank()) {
                    NexaBus.updateLiveCaption(detail)
                }
            }
            "command_result" -> {
                val id = obj.optString("id")
                val ok = obj.optBoolean("ok", false)
                val speak = obj.optString("speak", "")
                val display = obj.optString("display", "")
                val error = obj.optString("error", "")
                val output = when {
                    ok && display.isNotBlank() && speak.isNotBlank() && display != speak -> "$speak\n\n$display"
                    ok && speak.isNotBlank() -> speak
                    ok && display.isNotBlank() -> display
                    ok -> "PC command completed."
                    error.isNotBlank() -> "PC error: $error"
                    else -> "PC command failed."
                }
                pendingCommands.remove(id)?.complete(ToolResult(success = ok, output = output))
            }
            "pc_task" -> {
                handlePcTask(ws, obj)
            }
        }
    }

    private fun handlePcTask(ws: WebSocket, obj: JSONObject) {
        val taskId = obj.optString("id", "task-${System.currentTimeMillis()}")
        val taskText = obj.optString("task", "")
        val toolName = obj.optString("tool", "").takeIf { it.isNotBlank() && it != "null" }
        val argsObj = obj.optJSONObject("args") ?: JSONObject()

        scope.launch {
            if (toolName != null) {
                val result = com.nexa.mobile.ai.ToolRegistry.createDefaultExecutor(appContext).executeTool(toolName, argsObj.toString())
                val ack = JSONObject().apply {
                    put("type", "pc_task_result")
                    put("id", taskId)
                    put("ok", result.success)
                    put("result", result.output)
                    put("error", if (result.success) JSONObject.NULL else result.output)
                }
                ws.send(ack.toString())
            } else if (taskText.isNotBlank()) {
                NexaBus.addMessage(
                    ChatMessage(
                        role = "system",
                        text = "Task from PC: $taskText",
                        source = BrainSource.PC_GATEWAY
                    )
                )
                NexaBus.submitUserQuery(taskText)
                val ack = JSONObject().apply {
                    put("type", "pc_task_result")
                    put("id", taskId)
                    put("ok", true)
                    put("result", "Dispatched to mobile assistant")
                    put("error", JSONObject.NULL)
                }
                ws.send(ack.toString())
            } else {
                val ack = JSONObject().apply {
                    put("type", "pc_task_result")
                    put("id", taskId)
                    put("ok", false)
                    put("result", "")
                    put("error", "Empty pc_task payload")
                }
                ws.send(ack.toString())
            }
        }
    }

    private fun cleanupSocket(ws: WebSocket) {
        if (webSocket !== ws) return
        if (webSocket === ws) {
            webSocket = null
        }
        isConnectedFlag = false
        heartbeatJob?.cancel()
        heartbeatJob = null
        pendingCommands.values.forEach {
            it.complete(ToolResult(success = false, output = "PC Gateway disconnected."))
        }
        pendingCommands.clear()
    }

    private fun disconnectInternal() {
        heartbeatJob?.cancel()
        heartbeatJob = null
        isConnectedFlag = false
        webSocket?.let { ws -> runCatching { ws.close(1000, "Client reset") }; cleanupSocket(ws) }
        webSocket = null
    }

    private suspend fun delayInterruptible(totalMs: Long) {
        val step = 1000L
        var elapsed = 0L
        while (elapsed < totalMs && !manualReconnectSignal.get()) {
            delay(step)
            elapsed += step
        }
    }

    private fun isNetworkAvailable(): Boolean {
        val cm = appContext.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return true
        val network = cm.activeNetwork ?: return false
        val caps = cm.getNetworkCapabilities(network) ?: return false
        return caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
    }

    private fun normalizeWsUrl(raw: String): String {
        val trimmed = raw.trim()
        if (trimmed.isEmpty()) return ""
        return when {
            trimmed.startsWith("wss://", ignoreCase = true) ||
                trimmed.startsWith("ws://", ignoreCase = true) -> trimmed
            trimmed.startsWith("https://", ignoreCase = true) -> "wss://" + trimmed.removePrefix("https://").removePrefix("HTTPS://")
            trimmed.startsWith("http://", ignoreCase = true) -> "ws://" + trimmed.removePrefix("http://").removePrefix("HTTP://")
            else -> "wss://$trimmed"
        }
    }

    companion object {
        private const val RETRY_1M_MS = 60_000L
        private const val BACKOFF_30M_MS = 1_800_000L
        private const val HEARTBEAT_INTERVAL_MS = 30_000L

        @Volatile
        private var instance: CloudflareBridgeClient? = null

        fun get(context: Context): CloudflareBridgeClient {
            return instance ?: synchronized(this) {
                instance ?: CloudflareBridgeClient(context).also { instance = it }
            }
        }
    }
}
