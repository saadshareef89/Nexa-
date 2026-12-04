package com.nexa.mobile

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import androidx.activity.ComponentActivity
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Chat
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.DeleteSweep
import androidx.compose.material.icons.filled.Mic
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.Visibility
import androidx.compose.material.icons.filled.VisibilityOff
import androidx.compose.material.icons.filled.Warning
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import com.nexa.mobile.ai.HybridBrain
import com.nexa.mobile.ai.NvidiaNimClient
import com.nexa.mobile.core.NexaRuntime
import com.nexa.mobile.model.AiMode
import com.nexa.mobile.service.WakeWordService
import com.nexa.mobile.ui.components.SquishySlime
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.material3.Slider
import kotlinx.coroutines.launch
import com.nexa.mobile.core.NexaBus
import com.nexa.mobile.core.NexaSettingsStore
import com.nexa.mobile.model.CallDefault
import com.nexa.mobile.model.ChatMessage
import com.nexa.mobile.model.GatewayStatus
import com.nexa.mobile.model.SlimeState
import com.nexa.mobile.network.CloudflareBridgeClient
import com.nexa.mobile.service.FloatingSlimeService
import com.nexa.mobile.ui.components.VisualCardView
import com.nexa.mobile.ui.theme.NexaColors
import com.nexa.mobile.ui.theme.NexaTheme
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class MainActivity : ComponentActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        startCoreServicesIfPermitted()

        setContent {
            NexaTheme {
                NexaMainScreen(
                    onRequestRuntimePermissions = { launcher ->
                        val perms = mutableListOf(Manifest.permission.RECORD_AUDIO)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            perms.add(Manifest.permission.POST_NOTIFICATIONS)
                        }
                        launcher.launch(perms.toTypedArray())
                    },
                    onStartServices = { startCoreServicesIfPermitted() }
                )
            }
        }
    }

    private fun startCoreServicesIfPermitted() {
        NexaRuntime.initialize(applicationContext)
        CloudflareBridgeClient.get(this).start()
        val settings = NexaSettingsStore.get(this).current
        if (Settings.canDrawOverlays(this) && settings.miniSlimeVisible) {
            FloatingSlimeService.start(this)
        }
        val hasMic = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
        if (hasMic) {
            startWakeWordServiceSafely()
            if(intent.getBooleanExtra("voice_assist",false)) {
                intent.removeExtra("voice_assist")
                WakeWordService.start(this,true)
            }
        }
    }

    override fun onNewIntent(intent: Intent) { super.onNewIntent(intent); setIntent(intent); startCoreServicesIfPermitted() }
    override fun onResume() { super.onResume(); startCoreServicesIfPermitted() }
    private fun startWakeWordServiceSafely() = WakeWordService.start(this)

}

@Composable
private fun NexaMainScreen(
    onRequestRuntimePermissions: (androidx.activity.result.ActivityResultLauncher<Array<String>>) -> Unit,
    onStartServices: () -> Unit
) {
    val context = LocalContext.current
    var selectedTab by remember { mutableIntStateOf(0) } // 0 = Chat, 1 = Settings
    val gatewayStatus by NexaBus.gatewayStatus.collectAsState()
    val gatewayDetail by NexaBus.gatewayStatusDetail.collectAsState()

    val permissionLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.RequestMultiplePermissions()
    ) {
        onStartServices()
    }

    LaunchedEffect(Unit) {
        val hasMic = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
        if (!hasMic) {
            onRequestRuntimePermissions(permissionLauncher)
        }
    }

    Scaffold(
        containerColor = NexaColors.BgDark,
        topBar = {
            NexaTopBar(
                selectedTab = selectedTab,
                onSelectTab = { selectedTab = it },
                gatewayStatus = gatewayStatus,
                gatewayDetail = gatewayDetail
            )
        }
    ) { padding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
        ) {
            if (selectedTab == 0) {
                ChatScreen()
            } else {
                SettingsScreen(
                    onRequestAudioPermission = { onRequestRuntimePermissions(permissionLauncher) },
                    onStartServices = onStartServices
                )
            }
        }
    }
}

@Composable
private fun NexaTopBar(
    selectedTab: Int,
    onSelectTab: (Int) -> Unit,
    gatewayStatus: GatewayStatus,
    gatewayDetail: String
) {
    Surface(
        color = NexaColors.SurfaceDark,
        border = BorderStroke(1.dp, NexaColors.BorderSubtle)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 14.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Image(
                    painter = painterResource(id = R.drawable.nexa_logo),
                    contentDescription = "Nexa Logo",
                    modifier = Modifier
                        .size(34.dp)
                        .clip(CircleShape)
                )
                Spacer(modifier = Modifier.width(10.dp))
                Column {
                    Text(
                        text = "Nexa Mobile",
                        color = NexaColors.TextPrimary,
                        fontSize = 16.sp,
                        fontWeight = FontWeight.Bold
                    )
                    val dotColor = when (gatewayStatus) {
                        GatewayStatus.CONNECTED -> NexaColors.EmeraldOk
                        GatewayStatus.CONNECTING, GatewayStatus.RETRY_1M -> NexaColors.AmberWarn
                        GatewayStatus.BACKOFF_30M, GatewayStatus.OFFLINE -> NexaColors.RedError
                        GatewayStatus.DISABLED -> NexaColors.TextSecondary
                    }
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Box(
                            modifier = Modifier
                                .size(7.dp)
                                .clip(CircleShape)
                                .background(dotColor)
                        )
                        Spacer(modifier = Modifier.width(5.dp))
                        Text(
                            text = "PC: $gatewayDetail",
                            color = NexaColors.TextSecondary,
                            fontSize = 11.sp,
                            maxLines = 1
                        )
                    }
                }
            }

            Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                IconButton(onClick = { onSelectTab(0) }) {
                    Icon(
                        imageVector = Icons.AutoMirrored.Filled.Chat,
                        contentDescription = "Chat",
                        tint = if (selectedTab == 0) NexaColors.CyanPrimary else NexaColors.TextSecondary
                    )
                }
                IconButton(onClick = { onSelectTab(1) }) {
                    Icon(
                        imageVector = Icons.Default.Settings,
                        contentDescription = "Settings",
                        tint = if (selectedTab == 1) NexaColors.CyanPrimary else NexaColors.TextSecondary
                    )
                }
            }
        }
    }
}

@Composable
private fun ChatScreen() {
    val context = LocalContext.current
    val messages by NexaBus.messages.collectAsState()
    val slimeState by NexaBus.slimeState.collectAsState()
    val caption by NexaBus.liveCaption.collectAsState()
    val voiceStatus by NexaBus.voiceStatus.collectAsState()
    val aiStatus by NexaBus.aiStatus.collectAsState()
    var inputText by remember { mutableStateOf("") }
    val listState = rememberLazyListState()

    LaunchedEffect(messages.size) {
        if (messages.isNotEmpty()) {
            listState.animateScrollToItem(messages.size - 1)
        }
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .imePadding()
    ) {
        Text(
            text = when (slimeState) {
                SlimeState.LISTENING -> caption.ifBlank { "Listening…" }
                SlimeState.THINKING -> aiStatus
                SlimeState.SPEAKING -> caption.ifBlank { "Speaking…" }
                else -> voiceStatus
            }, color = NexaColors.TextSecondary, fontSize = 12.sp, maxLines = 2,
            modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp)
        )
        if (messages.isEmpty()) {
            Box(
                modifier = Modifier
                    .weight(1f)
                    .fillMaxWidth()
                    .padding(24.dp),
                contentAlignment = Alignment.Center
            ) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    SquishySlime(Modifier.size(120.dp), slimeState)
                    Spacer(modifier = Modifier.height(14.dp))
                    Text(
                        text = "Hey, I'm Nexa",
                        color = NexaColors.TextPrimary,
                        fontSize = 20.sp,
                        fontWeight = FontWeight.Bold
                    )
                    Spacer(modifier = Modifier.height(6.dp))
                    Text(
                        text = "Enable Hey Nexa in Settings, tap the slime, or type below.",
                        color = NexaColors.TextSecondary,
                        fontSize = 13.sp
                    )
                    Spacer(modifier = Modifier.height(16.dp))
                    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        QuickPromptChip("What's on my PC?") {
                            NexaBus.submitUserQuery("What is going on my PC?")
                        }
                        QuickPromptChip("Device status") {
                            NexaBus.submitUserQuery("Device status")
                        }
                    }
                }
            }
        } else {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 14.dp, vertical = 4.dp),
                horizontalArrangement = Arrangement.End
            ) {
                IconButton(
                    onClick = { NexaBus.clearHistory() },
                    modifier = Modifier.size(28.dp)
                ) {
                    Icon(
                        imageVector = Icons.Default.DeleteSweep,
                        contentDescription = "Clear Chat",
                        tint = NexaColors.TextSecondary,
                        modifier = Modifier.size(18.dp)
                    )
                }
            }

            LazyColumn(
                state = listState,
                contentPadding = PaddingValues(horizontal = 14.dp, vertical = 8.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp),
                modifier = Modifier.weight(1f)
            ) {
                items(messages, key = { it.id }) { msg ->
                    ChatMessageItem(msg)
                }
            }
        }

        // Bottom Input Bar
        Surface(
            color = NexaColors.SurfaceDark,
            border = BorderStroke(1.dp, NexaColors.BorderSubtle)
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 10.dp, vertical = 8.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                IconButton(onClick = { WakeWordService.start(context, true) }) {
                    Icon(
                        imageVector = Icons.Default.Mic,
                        contentDescription = "Voice Input",
                        tint = if (slimeState == SlimeState.LISTENING) {
                            NexaColors.EmeraldOk
                        } else {
                            NexaColors.CyanPrimary
                        }
                    )
                }

                OutlinedTextField(
                    value = inputText,
                    onValueChange = { inputText = it },
                    placeholder = {
                        Text(
                            text = if (slimeState == SlimeState.THINKING) "Nexa is thinking..." else "Message Nexa...",
                            color = NexaColors.TextSecondary,
                            fontSize = 14.sp
                        )
                    },
                    singleLine = false,
                    maxLines = 4,
                    shape = RoundedCornerShape(22.dp),
                    colors = OutlinedTextFieldDefaults.colors(
                        focusedBorderColor = NexaColors.CyanPrimary,
                        unfocusedBorderColor = NexaColors.BorderSubtle,
                        focusedTextColor = NexaColors.TextPrimary,
                        unfocusedTextColor = NexaColors.TextPrimary
                    ),
                    modifier = Modifier.weight(1f)
                )

                Spacer(modifier = Modifier.width(6.dp))

                IconButton(
                    onClick = {
                        if (inputText.isNotBlank()) {
                            NexaBus.submitUserQuery(inputText)
                            inputText = ""
                        }
                    },
                    enabled = inputText.isNotBlank()
                ) {
                    Icon(
                        imageVector = Icons.AutoMirrored.Filled.Send,
                        contentDescription = "Send",
                        tint = if (inputText.isNotBlank()) NexaColors.CyanPrimary else NexaColors.TextSecondary
                    )
                }
            }
        }
    }
}

@Composable
private fun QuickPromptChip(text: String, onClick: () -> Unit) {
    Surface(
        shape = RoundedCornerShape(18.dp),
        color = NexaColors.SurfaceCard,
        border = BorderStroke(1.dp, NexaColors.CyanPrimary.copy(alpha = 0.4f)),
        modifier = Modifier.clickable(onClick = onClick)
    ) {
        Text(
            text = text,
            color = NexaColors.CyanPrimary,
            fontSize = 12.sp,
            modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp)
        )
    }
}

@Composable
private fun ChatMessageItem(message: ChatMessage) {
    val isUser = message.role == "user"
    val timeStr = remember(message.timestamp) {
        SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date(message.timestamp))
    }

    Column(
        modifier = Modifier.fillMaxWidth(),
        horizontalAlignment = if (isUser) Alignment.End else Alignment.Start
    ) {
        Surface(
            shape = RoundedCornerShape(
                topStart = 16.dp,
                topEnd = 16.dp,
                bottomStart = if (isUser) 16.dp else 4.dp,
                bottomEnd = if (isUser) 4.dp else 16.dp
            ),
            color = if (isUser) NexaColors.CyanPrimary.copy(alpha = 0.18f) else NexaColors.SurfaceCard,
            border = BorderStroke(
                1.dp,
                if (isUser) NexaColors.CyanPrimary.copy(alpha = 0.45f) else NexaColors.BorderSubtle
            ),
            modifier = Modifier.widthIn(max = 310.dp)
        ) {
            Column(modifier = Modifier.padding(12.dp)) {
                if (!isUser) {
                    Text(
                        text = "${message.source.label} • $timeStr",
                        color = NexaColors.CyanPrimary,
                        fontSize = 10.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                    Spacer(modifier = Modifier.height(4.dp))
                }
                Text(
                    text = message.text,
                    color = NexaColors.TextPrimary,
                    fontSize = 14.sp,
                    lineHeight = 20.sp
                )
                if (isUser) {
                    Spacer(modifier = Modifier.height(3.dp))
                    Text(
                        text = timeStr,
                        color = NexaColors.TextSecondary,
                        fontSize = 10.sp,
                        modifier = Modifier.align(Alignment.End)
                    )
                }
            }
        }

        if (message.cards.isNotEmpty()) {
            Spacer(modifier = Modifier.height(6.dp))
            Column(
                verticalArrangement = Arrangement.spacedBy(6.dp),
                modifier = Modifier.widthIn(max = 310.dp)
            ) {
                message.cards.forEach { card ->
                    VisualCardView(card = card)
                }
            }
        }
    }
}

@Composable
private fun SettingsScreen(onRequestAudioPermission: () -> Unit, onStartServices: () -> Unit) {
    val context = LocalContext.current
    val store = remember { NexaSettingsStore.get(context) }
    val cfg by store.settings.collectAsState()
    val scope = rememberCoroutineScope()
    var visible by remember { mutableStateOf(false) }
    var key by remember(cfg.nvidiaApiKey) { mutableStateOf(cfg.nvidiaApiKey) }
    var model by remember(cfg.nvidiaModel) { mutableStateOf(cfg.nvidiaModel) }
    var testResult by remember { mutableStateOf("") }
    var testing by remember { mutableStateOf(false) }
    val voice by NexaBus.voiceStatus.collectAsState()
    val wake by NexaBus.wakeStatus.collectAsState()
    val tts by NexaBus.ttsStatus.collectAsState()
    val brain by NexaBus.aiStatus.collectAsState()
    val gateway by NexaBus.gatewayStatusDetail.collectAsState()
    val permissions = rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { onStartServices() }
    fun openSettings(action: String, packageUri: Boolean = false) {
        runCatching { context.startActivity(Intent(action).apply { if(packageUri) data=Uri.parse("package:${context.packageName}") }) }
    }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp),verticalArrangement=Arrangement.spacedBy(16.dp)) {
        SettingsSection("Your AI") {
            Text("Adaptive handles clear local actions immediately and uses NVIDIA for other requests. Local mode uses bundled Needle on ARM phones, with the built-in command router as fallback.",color=NexaColors.TextSecondary,fontSize=12.sp)
            AiMode.entries.forEach { option ->
                FilterChip(selected=cfg.aiMode==option,onClick={store.update{it.copy(aiMode=option)}},label={Text(option.label)})
            }
            Text("Current: $brain",color=NexaColors.CyanPrimary,fontSize=12.sp)
            OutlinedTextField(key,{key=it; testResult=""},label={Text("NVIDIA API key")},singleLine=true,
                visualTransformation=if(visible) VisualTransformation.None else PasswordVisualTransformation(),
                trailingIcon={TextButton(onClick={visible=!visible}){Text(if(visible) "Hide" else "Show")}},modifier=Modifier.fillMaxWidth())
            OutlinedTextField(model,{model=it;testResult=""},label={Text("NVIDIA model identifier")},singleLine=true,modifier=Modifier.fillMaxWidth())
            Row(horizontalArrangement=Arrangement.spacedBy(8.dp)) {
                Button(onClick={store.update{it.copy(nvidiaApiKey=key.trim(),nvidiaModel=model.trim())};testResult="Saved."}){Text("Save AI settings")}
                OutlinedButton(enabled=!testing,onClick={
                    val testKey=key; val testModel=model
                    testing=true;testResult="Testing selected model…"
                    scope.launch { try {
                        val result = NvidiaNimClient(context).testConnection(testKey,testModel)
                        testResult = if (key == testKey && model == testModel) result else "Key or model changed. Test again."
                    } finally { testing=false } }
                }){Text(if(testing) "Testing…" else "Test key")}
            }
            if(testResult.isNotBlank()) Text(testResult,color=NexaColors.TextPrimary,fontSize=12.sp)
            Text("Cloud requests are paced, and rate-limit errors are shown. Your provider controls quotas and model access.",color=NexaColors.TextSecondary,fontSize=11.sp)
        }
        SettingsSection("Voice & wake word") {
            Text("Microphone: $voice\nWake word: $wake\nSpeech output: $tts",color=NexaColors.TextPrimary,fontSize=12.sp)
            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween,verticalAlignment=Alignment.CenterVertically) {
                Text("Hey Nexa / Hey Nexta",color=NexaColors.TextPrimary)
                Switch(cfg.wakeWordEnabled,{v->store.update{it.copy(wakeWordEnabled=v)};onStartServices()})
            }
            Text("Wake listening works locally while the voice service is running. Always-on software listening uses battery. Lock-screen support depends on Android and your phone's background settings.",color=NexaColors.TextSecondary,fontSize=12.sp)
            OutlinedTextField(cfg.speechLanguage,{v->store.update{it.copy(speechLanguage=v)}},label={Text("Speech language (e.g. en-US or en-IN)")},singleLine=true,modifier=Modifier.fillMaxWidth())
            OutlinedTextField(cfg.ttsVoice,{v->store.update{it.copy(ttsVoice=v)}},label={Text("Edge voice (e.g. en-US-AvaNeural)")},singleLine=true,modifier=Modifier.fillMaxWidth())
            Row(horizontalArrangement=Arrangement.spacedBy(8.dp)) {
                OutlinedButton(onClick={WakeWordService.start(context,true)}){Text("Test microphone")}
                OutlinedButton(onClick={NexaRuntime.voice.speakChunk("Hi, I'm Nexa. Your voice is ready.")}){Text("Test voice")}
            }
            TextButton(onClick={NexaRuntime.voice.stopSpeaking()}){Text("Stop speech")}
            TextButton(onClick={onRequestAudioPermission()}){Text("Allow microphone / notifications")}
            TextButton(onClick={openSettings(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,true)}){Text("App permissions & battery settings")}
        }
        SettingsSection("Squishy companion") {
            SquishySlime(Modifier.size(100.dp),lowPower=cfg.lowPowerMode)
            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween,verticalAlignment=Alignment.CenterVertically) {
                Text("Show floating slime",color=NexaColors.TextPrimary)
                Switch(cfg.miniSlimeVisible,{v->store.update{it.copy(miniSlimeVisible=v)};if(v)onStartServices()})
            }
            Text("Drag to dock. Tap to chat. Double tap to talk. Hold to hide. A detected wake phrase brings Nexa back while voice listening is active.",color=NexaColors.TextSecondary,fontSize=12.sp)
            Text("Size",color=NexaColors.TextPrimary)
            Slider(cfg.slimeScale,{v->store.update{it.copy(slimeScale=v)}},valueRange=0.75f..1.4f)
            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween,verticalAlignment=Alignment.CenterVertically) {
                Text("Low power animations",color=NexaColors.TextPrimary)
                Switch(cfg.lowPowerMode,{v->store.update{it.copy(lowPowerMode=v)}})
            }
            TextButton(onClick={openSettings(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,true)}){Text("Allow floating companion")}
            OutlinedButton(onClick={store.update{it.copy(miniSlimeVisible=false,wakeWordEnabled=false,advancedAccessibility=false)}
                com.nexa.mobile.tools.NexaAccessibilityService.instance?.disableSelf()
                context.stopService(Intent(context,WakeWordService::class.java))}){Text("Pause Nexa")}
            Text("Pause Nexa hides the overlay, stops voice listening and disables Nexa's optional accessibility service. Re-enable automation in Android settings when needed. Payment apps may have additional checks.",color=NexaColors.TextSecondary,fontSize=12.sp)
        }
        SettingsSection("Android integration") {
            Text("Choose Nexa as your digital assistant for supported system shortcuts. This does not grant unrestricted control or guaranteed hardware hotword access.",color=NexaColors.TextSecondary,fontSize=12.sp)
            OutlinedButton(onClick={
                if(Build.VERSION.SDK_INT>=29) {
                    val roles=context.getSystemService(android.app.role.RoleManager::class.java)
                    if(roles.isRoleAvailable(android.app.role.RoleManager.ROLE_ASSISTANT)) context.startActivity(roles.createRequestRoleIntent(android.app.role.RoleManager.ROLE_ASSISTANT))
                    else openSettings(Settings.ACTION_VOICE_INPUT_SETTINGS)
                } else openSettings(Settings.ACTION_VOICE_INPUT_SETTINGS)
            }){Text("Choose default assistant")}
            TextButton(onClick={openSettings(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)}){Text("Review background battery settings")}
            Text("On Oppo/ColorOS, review Nexa's background activity and auto-launch settings if listening stops. Android force-stop still requires reopening Nexa.",color=NexaColors.TextSecondary,fontSize=12.sp)
            TextButton(onClick={
                val perms=mutableListOf(Manifest.permission.CAMERA,Manifest.permission.READ_CONTACTS)
                if(Build.VERSION.SDK_INT>=31)perms.add(Manifest.permission.BLUETOOTH_CONNECT)
                permissions.launch(perms.toTypedArray())
            }){Text("Enable flashlight / contacts / Bluetooth tools")}
            Text("Core voice, timers and alarms do not require accessibility.",color=NexaColors.TextSecondary,fontSize=12.sp)
            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween,verticalAlignment=Alignment.CenterVertically) {
                Text("Optional screen automation",color=NexaColors.TextPrimary)
                Switch(cfg.advancedAccessibility,{v->
                    store.update{it.copy(advancedAccessibility=v)}
                    if(!v) com.nexa.mobile.tools.NexaAccessibilityService.instance?.disableSelf()
                })
            }
            if(cfg.advancedAccessibility) {
                Text("May conflict with payment apps. Disable the service in Android settings when needed.",color=NexaColors.AmberWarn,fontSize=12.sp)
                TextButton(onClick={openSettings(Settings.ACTION_ACCESSIBILITY_SETTINGS)}){Text("Accessibility settings")}
            }
        }
        SettingsSection("PC connection") {
            OutlinedTextField(cfg.pcGatewayUrl,{v->store.update{it.copy(pcGatewayUrl=v)}},label={Text("Gateway URL (wss:// recommended)")},singleLine=true,modifier=Modifier.fillMaxWidth())
            OutlinedTextField(cfg.pcBridgeToken,{v->store.update{it.copy(pcBridgeToken=v)}},label={Text("PC pairing token")},visualTransformation=PasswordVisualTransformation(),singleLine=true,modifier=Modifier.fillMaxWidth())
            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween,verticalAlignment=Alignment.CenterVertically) {
                Text("Auto-connect",color=NexaColors.TextPrimary)
                Switch(cfg.autoConnectPc,{v->store.update{it.copy(autoConnectPc=v)}})
            }
            Text(gateway,color=NexaColors.TextSecondary,fontSize=12.sp)
            TextButton(onClick={NexaBus.requestPcReconnect()}){Text("Reconnect")}
        }
        SettingsSection("Calling preference") {
            CallDefault.entries.forEach { option -> FilterChip(selected=cfg.callDefault==option,onClick={store.update{it.copy(callDefault=option)}},label={Text(option.label)}) }
        }
    }
}

@Composable
private fun SettingsSection(
    title: String,
    content: @Composable () -> Unit
) {
    Surface(
        shape = RoundedCornerShape(16.dp),
        color = NexaColors.SurfaceCard,
        border = BorderStroke(1.dp, NexaColors.BorderSubtle),
        modifier = Modifier.fillMaxWidth()
    ) {
        Column(modifier = Modifier.padding(14.dp)) {
            Text(
                text = title,
                color = NexaColors.CyanPrimary,
                fontSize = 13.sp,
                fontWeight = FontWeight.SemiBold
            )
            Spacer(modifier = Modifier.height(10.dp))
            content()
        }
    }
}

@Composable
private fun PermissionRow(
    label: String,
    granted: Boolean,
    actionLabel: String,
    onAction: () -> Unit
) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            modifier = Modifier.weight(1f)
        ) {
            Icon(
                imageVector = if (granted) Icons.Default.CheckCircle else Icons.Default.Warning,
                contentDescription = null,
                tint = if (granted) NexaColors.EmeraldOk else NexaColors.AmberWarn,
                modifier = Modifier.size(18.dp)
            )
            Spacer(modifier = Modifier.width(8.dp))
            Text(
                text = label,
                color = NexaColors.TextPrimary,
                fontSize = 12.sp
            )
        }
        Button(
            onClick = onAction,
            colors = ButtonDefaults.buttonColors(
                containerColor = if (granted) NexaColors.SurfaceDark else NexaColors.CyanPrimary,
                contentColor = if (granted) NexaColors.TextSecondary else Color.Black
            ),
            contentPadding = PaddingValues(horizontal = 12.dp, vertical = 4.dp),
            modifier = Modifier.height(32.dp)
        ) {
            Text(if (granted) "Manage" else actionLabel, fontSize = 11.sp)
        }
    }
}

private fun isAccessibilityEnabled(context: Context): Boolean {
    val expected = "${context.packageName}/com.nexa.mobile.tools.NexaAccessibilityService"
    val enabled = Settings.Secure.getString(
        context.contentResolver,
        Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
    ) ?: return false
    return enabled.split(':').any { it.equals(expected, ignoreCase = true) }
}
