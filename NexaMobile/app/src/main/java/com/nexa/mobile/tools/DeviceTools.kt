package com.nexa.mobile.tools

import android.Manifest
import android.annotation.SuppressLint
import android.app.NotificationManager
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.media.AudioManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.net.wifi.WifiManager
import android.net.wifi.WifiNetworkSuggestion
import android.os.BatteryManager
import android.os.Build
import android.provider.AlarmClock
import android.provider.CalendarContract
import android.provider.ContactsContract
import android.provider.Settings
import android.provider.Telephony
import android.telephony.SmsManager
import androidx.core.content.ContextCompat
import com.nexa.mobile.core.NexaBus
import com.nexa.mobile.core.NexaSettingsStore
import com.nexa.mobile.model.CallDefault
import com.nexa.mobile.model.ToolResult
import com.nexa.mobile.network.CloudflareBridgeClient
import org.json.JSONObject
import java.net.URLEncoder
import java.util.Locale

class DeviceTools(private val context: Context) {

    private val appContext = context.applicationContext

    suspend fun executeTool(name: String, argsJson: String): ToolResult {
        val args = runCatching { if (argsJson.isBlank()) JSONObject() else JSONObject(argsJson) }
            .getOrElse { return ToolResult(false, "Invalid tool arguments.") }
        val locked = (appContext.getSystemService(Context.KEYGUARD_SERVICE) as android.app.KeyguardManager).isKeyguardLocked
        if (locked && name !in setOf("set_alarm", "set_timer", "set_volume", "toggle_flashlight", "get_device_status", "device_status")) {
            return ToolResult(false, "Unlock your phone before this action.")
        }
        val screenTools = setOf("get_screen_tree","read_screen","tap_text","tap_coords","swipe","scroll","type_text","press_back","press_home","press_recents","skip_youtube_ad","take_screenshot","read_notifications")
        if(name in screenTools && !NexaSettingsStore.get(appContext).current.advancedAccessibility) {
            return ToolResult(false, "Optional screen automation is disabled. Core tools work without accessibility.")
        }

        return try {
            when (name.lowercase(Locale.ROOT).trim()) {
                "open_app" -> openApp(args.optString("app_name", args.optString("name", "")))
                "toggle_bluetooth" -> {
                    val enableArg = if (args.has("enable")) args.optBoolean("enable") else null
                    val deviceName = args.optString("device_name", args.optString("name", "")).trim()
                    if (deviceName.isNotEmpty() && enableArg != false) {
                        val toggleRes = toggleBluetooth(true)
                        val connRes = connectBluetooth(deviceName)
                        if (connRes.success) connRes else ToolResult(toggleRes.success, "${toggleRes.output} ${connRes.output}".trim())
                    } else {
                        toggleBluetooth(enableArg)
                    }
                }
                "connect_bluetooth" -> connectBluetooth(
                    args.optString("device_name", args.optString("name", ""))
                )
                "list_wifi" -> listWifi()
                "connect_wifi" -> connectWifi(
                    args.optString("ssid", ""),
                    args.optString("password", "").takeIf { it.isNotBlank() }
                )
                "make_call", "call_contact" -> makeCall(
                    args.optString("contact", args.optString("target", args.optString("number", ""))),
                    args.optString("mode", args.optString("via", "")).takeIf { it.isNotBlank() }
                )
                "search_youtube" -> {
                    val query = args.optString("query").trim()
                    if (query.isBlank()) return ToolResult(false, "What should I search for on YouTube?")
                    val uri = Uri.parse("https://www.youtube.com/results").buildUpon()
                        .appendQueryParameter("search_query", query).build()
                    val intent = Intent(Intent.ACTION_VIEW, uri).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    try {
                        appContext.startActivity(Intent(intent).setPackage("com.google.android.youtube"))
                    } catch (_: android.content.ActivityNotFoundException) {
                        appContext.startActivity(intent)
                    }
                    ToolResult(true, "Opened YouTube results for $query.")
                }
                "send_whatsapp" -> sendWhatsApp(
                    args.optString("recipient", args.optString("contact", args.optString("target", args.optString("number", "")))),
                    args.optString("message", args.optString("text", ""))
                )
                "set_alarm" -> setAlarm(
                    args.optInt("hour", 7),
                    args.optInt("minute", 0),
                    args.optString("label", "Nexa Alarm")
                )
                "set_timer" -> setTimer(
                    args.optInt("seconds", 60),
                    args.optString("label", "Nexa Timer")
                )
                "set_calendar", "add_calendar_event" -> addCalendarEvent(
                    title = args.optString("title", "Nexa Event"),
                    startMillis = args.optLong("start_millis", System.currentTimeMillis() + 3600_000L),
                    endMillis = args.optLong("end_millis", 0L).takeIf { it > 0L },
                    description = args.optString("description", "")
                )
                "set_volume" -> setVolume(
                    args.optString("stream", "music"),
                    args.optInt("level", args.optInt("percent", 50))
                )
                "set_brightness" -> setBrightness(
                    args.optInt("level", args.optInt("percent", 50))
                )
                "toggle_flashlight" -> toggleFlashlight(
                    if (args.has("enable")) args.optBoolean("enable") else null
                )
                "toggle_dnd" -> toggleDnd(
                    if (args.has("enable")) args.optBoolean("enable") else null
                )
                "take_screenshot" -> takeScreenshot()
                "read_notifications" -> readNotifications(args.optInt("limit", 10))
                "send_sms" -> sendSms(
                    args.optString("recipient", args.optString("contact", args.optString("number", ""))),
                    args.optString("message", args.optString("text", ""))
                )
                "read_sms" -> readSms(args.optInt("limit", 5))
                "search_contacts" -> searchContacts(args.optString("query", ""))
                "device_status", "get_device_status" -> getDeviceStatus()

                // Accessibility UI automation tools
                "get_screen_tree", "read_screen" -> getScreenTree()
                "tap_text" -> tapText(
                    args.optString("text", ""),
                    args.optBoolean("exact", false)
                )
                "tap_coords" -> tapCoords(
                    args.optDouble("x", 0.0).toFloat(),
                    args.optDouble("y", 0.0).toFloat()
                )
                "swipe", "scroll" -> {
                    val dir = args.optString("direction", "")
                    if (dir.isNotBlank()) {
                        scrollDirection(dir)
                    } else {
                        swipe(
                            args.optDouble("start_x", 500.0).toFloat(),
                            args.optDouble("start_y", 1400.0).toFloat(),
                            args.optDouble("end_x", 500.0).toFloat(),
                            args.optDouble("end_y", 500.0).toFloat(),
                            args.optLong("duration_ms", 320L)
                        )
                    }
                }
                "type_text" -> typeText(
                    args.optString("text", ""),
                    args.optString("target_hint", "").takeIf { it.isNotBlank() },
                    args.optBoolean("submit", false)
                )
                "press_back" -> globalNav("back")
                "press_home" -> globalNav("home")
                "press_recents" -> globalNav("recents")
                "skip_youtube_ad" -> skipYouTubeAd()

                // PC Gateway forwarding
                "pc_command" -> {
                    val cmd = args.optString("command", args.optString("text", ""))
                    if (cmd.isBlank()) {
                        ToolResult(false, "Missing 'command' for pc_command.")
                    } else {
                        CloudflareBridgeClient.get(appContext).sendCommand(cmd)
                    }
                }

                else -> ToolResult(false, "Unknown tool: $name")
            }
        } catch (t: Throwable) {
            ToolResult(false, "Tool '$name' failed: ${t.message ?: "unknown error"}")
        }
    }

    fun openApp(appName: String): ToolResult {
        val query = appName.trim()
        if (query.isEmpty()) return ToolResult(false, "Please specify an app name.")

        val pm = appContext.packageManager
        val mainIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val apps = pm.queryIntentActivities(mainIntent, 0)

        val match = apps.firstOrNull { info ->
            val label = info.loadLabel(pm).toString()
            label.equals(query, ignoreCase = true) || info.activityInfo.packageName.equals(query, ignoreCase = true)
        } ?: apps.firstOrNull { info ->
            val label = info.loadLabel(pm).toString()
            label.contains(query, ignoreCase = true) || info.activityInfo.packageName.contains(query, ignoreCase = true)
        } ?: return ToolResult(false, "Could not find an installed app matching '$query'.")

        val pkg = match.activityInfo.packageName
        val label = match.loadLabel(pm).toString()
        val launchIntent = pm.getLaunchIntentForPackage(pkg)?.apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        } ?: return ToolResult(false, "Cannot launch $label ($pkg).")

        appContext.startActivity(launchIntent)
        return ToolResult(true, "Opened $label.")
    }

    @SuppressLint("MissingPermission")
    fun toggleBluetooth(enable: Boolean?): ToolResult {
        val bm = appContext.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        val adapter = bm?.adapter ?: return ToolResult(false, "Bluetooth is not supported on this device.")

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !hasPermission(Manifest.permission.BLUETOOTH_CONNECT)) {
            return ToolResult(false, "BLUETOOTH_CONNECT permission is required.")
        }

        val currentlyEnabled = adapter.isEnabled
        val target = enable ?: !currentlyEnabled

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val intent = Intent(Settings.ACTION_BLUETOOTH_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            appContext.startActivity(intent)
            return ToolResult(
                true,
                "Bluetooth is currently ${if (currentlyEnabled) "ON" else "OFF"}. Opened Bluetooth settings (Android 13+ restricts silent toggling)."
            )
        }

        @Suppress("DEPRECATION")
        val ok = if (target) adapter.enable() else adapter.disable()
        return if (ok) {
            ToolResult(true, "Bluetooth turned ${if (target) "ON" else "OFF"}.")
        } else {
            ToolResult(false, "Failed to change Bluetooth state.")
        }
    }

    @SuppressLint("MissingPermission")
    fun connectBluetooth(deviceName: String): ToolResult {
        val query = deviceName.trim()
        if (query.isEmpty()) return ToolResult(false, "Please specify a Bluetooth device name.")

        val bm = appContext.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        val adapter = bm?.adapter ?: return ToolResult(false, "Bluetooth is not supported.")

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !hasPermission(Manifest.permission.BLUETOOTH_CONNECT)) {
            return ToolResult(false, "BLUETOOTH_CONNECT permission is required.")
        }

        if (!adapter.isEnabled) {
            return ToolResult(false, "Bluetooth is currently OFF. Turn Bluetooth on first.")
        }

        val bonded = adapter.bondedDevices.orEmpty()
        val match = bonded.firstOrNull {
            (it.name ?: "").equals(query, ignoreCase = true)
        } ?: bonded.firstOrNull {
            (it.name ?: "").contains(query, ignoreCase = true)
        }

        if (match == null) {
            val pairedList = bonded.mapNotNull { it.name }.joinToString(", ").ifEmpty { "none" }
            val intent = Intent(Settings.ACTION_BLUETOOTH_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            appContext.startActivity(intent)
            return ToolResult(
                false,
                "No paired Bluetooth device matching '$query'. Paired devices: $pairedList. Opened Bluetooth settings."
            )
        }

        // Open Bluetooth settings so user/system completes profile audio handoff reliably across OEMs
        val intent = Intent(Settings.ACTION_BLUETOOTH_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        appContext.startActivity(intent)
        return ToolResult(
            true,
            "Found paired Bluetooth device '${match.name}' (${match.address}). Opened Bluetooth settings to complete connection."
        )
    }

    fun listWifi(): ToolResult {
        val cm = appContext.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        val wm = appContext.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager

        val activeNetwork = cm?.activeNetwork
        val caps = activeNetwork?.let { cm.getNetworkCapabilities(it) }
        val isWifiConnected = caps?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true

        @Suppress("DEPRECATION")
        val info = wm?.connectionInfo
        @Suppress("DEPRECATION")
        val ssid = info?.ssid?.replace("\"", "")?.takeIf { it != "<unknown ssid>" } ?: "Unknown"
        @Suppress("DEPRECATION")
        val linkSpeed = info?.linkSpeed ?: -1

        val status = if (isWifiConnected) {
            "Connected to Wi-Fi: $ssid (${linkSpeed} Mbps)"
        } else {
            "Wi-Fi is not currently connected."
        }
        return ToolResult(true, status)
    }

    fun connectWifi(ssid: String, password: String?): ToolResult {
        val targetSsid = ssid.trim()
        if (targetSsid.isEmpty()) {
            openWifiPanel()
            return ToolResult(true, "Opened Wi-Fi settings panel.")
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val wm = appContext.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
                ?: return ToolResult(false, "WifiManager unavailable.")
            val builder = WifiNetworkSuggestion.Builder().setSsid(targetSsid)
            if (!password.isNullOrBlank()) {
                builder.setWpa2Passphrase(password)
            }
            val suggestion = builder.build()
            val status = wm.addNetworkSuggestions(listOf(suggestion))
            openWifiPanel()
            return if (status == WifiManager.STATUS_NETWORK_SUGGESTIONS_SUCCESS) {
                ToolResult(true, "Added Wi-Fi suggestion for '$targetSsid' and opened Wi-Fi panel.")
            } else {
                ToolResult(true, "Opened Wi-Fi panel for '$targetSsid' (suggestion code: $status).")
            }
        } else {
            val intent = Intent(Settings.ACTION_WIFI_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            appContext.startActivity(intent)
            return ToolResult(true, "Opened Wi-Fi settings for '$targetSsid'.")
        }
    }

    private fun openWifiPanel() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            Intent(Settings.Panel.ACTION_WIFI)
        } else {
            Intent(Settings.ACTION_WIFI_SETTINGS)
        }.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        appContext.startActivity(intent)
    }

    fun makeCall(contactOrNumber: String, modeOverride: String? = null): ToolResult {
        val target = contactOrNumber.trim()
        if (target.isEmpty()) return ToolResult(false, "Please specify a contact name or phone number.")

        val resolvedNumber = resolvePhoneNumber(target)
        val effectiveMode = when (modeOverride?.lowercase(Locale.ROOT)?.trim()) {
            "sim", "phone" -> CallDefault.SIM
            "whatsapp", "wa" -> CallDefault.WHATSAPP
            "whatsapp_video", "wa_video" -> CallDefault.WHATSAPP
            else -> NexaSettingsStore.get(appContext).current.callDefault
        }

        if (effectiveMode == CallDefault.ASK) {
            return ToolResult(
                success = true,
                output = "Should I call $target via SIM phone or WhatsApp?"
            )
        }

        if (resolvedNumber == null) {
            return ToolResult(false, "Could not find a phone number for '$target'.")
        }

        if (effectiveMode == CallDefault.WHATSAPP) {
            val isVideo = modeOverride.equals("whatsapp_video", ignoreCase = true) ||
                modeOverride.equals("wa_video", ignoreCase = true)
            val cleanDigits = resolvedNumber.filter { it.isDigit() }
            if (cleanDigits.isEmpty()) {
                return ToolResult(false, "Invalid phone number for WhatsApp call: $resolvedNumber")
            }
            NexaAccessibilityService.pendingWhatsAppAction = PendingWhatsAppAction(
                type = if (isVideo) PendingWhatsAppType.VIDEO_CALL else PendingWhatsAppType.VOICE_CALL
            )
            val uri = Uri.parse("https://wa.me/$cleanDigits")
            val intent = Intent(Intent.ACTION_VIEW, uri).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            openWhatsApp(intent)
            val autoNote = if (NexaAccessibilityService.isConnected()) {
                "Auto-tapping WhatsApp call button."
            } else {
                "Opened WhatsApp chat (enable Accessibility for one-tap auto-call)."
            }
            return ToolResult(true, "Initiating WhatsApp call to $target ($resolvedNumber). $autoNote")
        }

        // SIM call
        val uri = Uri.parse("tel:${Uri.encode(resolvedNumber)}")
        val canCallDirectly = false
        val intent = Intent(if (canCallDirectly) Intent.ACTION_CALL else Intent.ACTION_DIAL, uri).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        appContext.startActivity(intent)
        return ToolResult(
            true,
            if (canCallDirectly) "Calling $target ($resolvedNumber) via SIM." else "Opened dialer for $target ($resolvedNumber)."
        )
    }

    fun sendWhatsApp(contactOrNumber: String, message: String): ToolResult {
        val target = contactOrNumber.trim()
        val msg = message.trim()
        if (target.isEmpty() || msg.isEmpty()) {
            return ToolResult(false, "Both contact/number and message are required for WhatsApp.")
        }

        val resolvedNumber = resolvePhoneNumber(target)
            ?: return ToolResult(false, "Could not find a phone number for '$target'.")
        val cleanDigits = resolvedNumber.filter { it.isDigit() }
        if (cleanDigits.isEmpty()) {
            return ToolResult(false, "Invalid phone number for WhatsApp: $resolvedNumber")
        }

        NexaAccessibilityService.pendingWhatsAppAction = null
        val encodedMsg = URLEncoder.encode(msg, "UTF-8")
        val uri = Uri.parse("https://api.whatsapp.com/send?phone=$cleanDigits&text=$encodedMsg")
        val intent = Intent(Intent.ACTION_VIEW, uri).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        openWhatsApp(intent)
        val autoNote = "Review and send the message in WhatsApp."
        return ToolResult(true, "Prepared WhatsApp message to $target ($resolvedNumber). $autoNote")
    }

    private fun openWhatsApp(intent: Intent) {
        for (pkg in listOf("com.whatsapp", "com.whatsapp.w4b")) {
            try {
                appContext.startActivity(Intent(intent).setPackage(pkg))
                return
            } catch (_: android.content.ActivityNotFoundException) {
                continue
            }
        }
        NexaAccessibilityService.pendingWhatsAppAction = null
        throw android.content.ActivityNotFoundException("Install WhatsApp or WhatsApp Business to use this action.")
    }

    fun setAlarm(hour: Int, minute: Int, label: String): ToolResult {
        if (hour !in 0..23 || minute !in 0..59) return ToolResult(false, "Alarm needs a valid 24-hour time.")
        val intent = Intent(AlarmClock.ACTION_SET_ALARM).apply {
            putExtra(AlarmClock.EXTRA_HOUR, hour.coerceIn(0, 23))
            putExtra(AlarmClock.EXTRA_MINUTES, minute.coerceIn(0, 59))
            putExtra(AlarmClock.EXTRA_MESSAGE, label.ifBlank { "Nexa Alarm" })
            putExtra(AlarmClock.EXTRA_SKIP_UI, true)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        if (intent.resolveActivity(appContext.packageManager) == null) return ToolResult(false, "Install or enable a Clock app that supports alarms.")
        appContext.startActivity(intent)
        return ToolResult(true, String.format(Locale.getDefault(), "Requested alarm for %02d:%02d in your Clock app. Check its confirmation.", hour, minute))
    }

    fun setTimer(seconds: Int, label: String): ToolResult {
        if(seconds !in 1..86400) return ToolResult(false, "Choose a timer from one second to 24 hours.")
        val safeSeconds = seconds
        val intent = Intent(AlarmClock.ACTION_SET_TIMER).apply {
            putExtra(AlarmClock.EXTRA_LENGTH, safeSeconds)
            putExtra(AlarmClock.EXTRA_MESSAGE, label.ifBlank { "Nexa Timer" })
            putExtra(AlarmClock.EXTRA_SKIP_UI, true)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        if (intent.resolveActivity(appContext.packageManager) == null) return ToolResult(false, "Install or enable a Clock app that supports timers.")
        appContext.startActivity(intent)
        return ToolResult(true, "Requested a $safeSeconds second timer in your Clock app. Check its confirmation.")
    }

    fun addCalendarEvent(
        title: String,
        startMillis: Long,
        endMillis: Long? = null,
        description: String = ""
    ): ToolResult {
        val intent = Intent(Intent.ACTION_INSERT).apply {
            data = CalendarContract.Events.CONTENT_URI
            putExtra(CalendarContract.Events.TITLE, title.ifBlank { "Nexa Event" })
            putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, startMillis)
            putExtra(CalendarContract.EXTRA_EVENT_END_TIME, endMillis ?: (startMillis + 3600_000L))
            if (description.isNotBlank()) {
                putExtra(CalendarContract.Events.DESCRIPTION, description)
            }
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        appContext.startActivity(intent)
        return ToolResult(true, "Opened calendar event creator for '$title'.")
    }

    fun setVolume(streamName: String, percent: Int): ToolResult {
        val am = appContext.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            ?: return ToolResult(false, "AudioManager unavailable.")
        val stream = when (streamName.lowercase(Locale.ROOT).trim()) {
            "ring", "ringer" -> AudioManager.STREAM_RING
            "alarm" -> AudioManager.STREAM_ALARM
            "call", "voice" -> AudioManager.STREAM_VOICE_CALL
            "notification", "notif" -> AudioManager.STREAM_NOTIFICATION
            else -> AudioManager.STREAM_MUSIC
        }
        val clamped = percent.coerceIn(0, 100)
        val maxVol = am.getStreamMaxVolume(stream)
        val targetVol = ((clamped / 100.0) * maxVol).toInt().coerceIn(0, maxVol)
        am.setStreamVolume(stream, targetVol, 0)
        return ToolResult(true, "Set $streamName volume to $clamped% ($targetVol/$maxVol).")
    }

    fun setBrightness(percent: Int): ToolResult {
        if (!Settings.System.canWrite(appContext)) {
            val intent = Intent(Settings.ACTION_MANAGE_WRITE_SETTINGS).apply {
                data = Uri.parse("package:${appContext.packageName}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            appContext.startActivity(intent)
            return ToolResult(false, "Modify system settings permission required. Opened permission screen.")
        }
        val clamped = percent.coerceIn(1, 100)
        val value = ((clamped / 100.0) * 255).toInt().coerceIn(1, 255)
        Settings.System.putInt(
            appContext.contentResolver,
            Settings.System.SCREEN_BRIGHTNESS_MODE,
            Settings.System.SCREEN_BRIGHTNESS_MODE_MANUAL
        )
        Settings.System.putInt(
            appContext.contentResolver,
            Settings.System.SCREEN_BRIGHTNESS,
            value
        )
        return ToolResult(true, "Screen brightness set to $clamped%.")
    }

    fun toggleFlashlight(enable: Boolean?): ToolResult {
        if(!hasPermission(Manifest.permission.CAMERA)) return ToolResult(false, "Allow Camera in Nexa Settings to use the flashlight.")
        val cm = appContext.getSystemService(Context.CAMERA_SERVICE) as? CameraManager
            ?: return ToolResult(false, "CameraManager unavailable.")
        val torchCameraId = cm.cameraIdList.firstOrNull { id ->
            val chars = cm.getCameraCharacteristics(id)
            chars.get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
        } ?: return ToolResult(false, "No camera with flashlight found.")

        val target = enable ?: !flashlightOn
        cm.setTorchMode(torchCameraId, target)
        flashlightOn = target
        return ToolResult(true, "Flashlight turned ${if (target) "ON" else "OFF"}.")
    }

    fun toggleDnd(enable: Boolean?): ToolResult {
        val nm = appContext.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return ToolResult(false, "NotificationManager unavailable.")
        if (!nm.isNotificationPolicyAccessGranted) {
            val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            appContext.startActivity(intent)
            return ToolResult(false, "Do Not Disturb access required. Opened DND permission settings.")
        }
        val currentlyDnd = nm.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL
        val target = enable ?: !currentlyDnd
        nm.setInterruptionFilter(
            if (target) NotificationManager.INTERRUPTION_FILTER_PRIORITY
            else NotificationManager.INTERRUPTION_FILTER_ALL
        )
        return ToolResult(true, "Do Not Disturb turned ${if (target) "ON" else "OFF"}.")
    }

    suspend fun takeScreenshot(): ToolResult {
        val service = NexaAccessibilityService.instance
            ?: return ToolResult(false, "Nexa Accessibility Service is not enabled.")
        val path = service.takeScreenshotToFile(appContext)
            ?: return ToolResult(false, "Failed to capture screenshot (requires Android 11+).")
        return ToolResult(true, "Screenshot saved to $path")
    }

    fun readNotifications(limit: Int): ToolResult {
        if (!NexaAccessibilityService.isConnected()) {
            return ToolResult(false, "Enable Nexa Accessibility Service to capture notifications.")
        }
        return ToolResult(true, NexaAccessibilityService.formatRecentNotifications(limit))
    }

    fun sendSms(contactOrNumber: String, message: String): ToolResult {
        val target = contactOrNumber.trim()
        val msg = message.trim()
        if (target.isEmpty() || msg.isEmpty()) {
            return ToolResult(false, "Both contact/number and message are required.")
        }
        val number = resolvePhoneNumber(target)
            ?: return ToolResult(false, "Could not find a phone number for '$target'.")

        val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:${Uri.encode(number)}")).apply {
            putExtra("sms_body", msg)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        appContext.startActivity(intent)
        return ToolResult(true, "Opened SMS app for $target ($number).")
    }

    fun readSms(limit: Int): ToolResult {
        if (!hasPermission(Manifest.permission.READ_SMS)) {
            return ToolResult(false, "READ_SMS permission is required.")
        }
        val results = mutableListOf<String>()
        val cursor = appContext.contentResolver.query(
            Telephony.Sms.Inbox.CONTENT_URI,
            arrayOf(Telephony.Sms.ADDRESS, Telephony.Sms.BODY, Telephony.Sms.DATE),
            null,
            null,
            "${Telephony.Sms.DATE} DESC"
        )
        cursor?.use { c ->
            val addrIdx = c.getColumnIndex(Telephony.Sms.ADDRESS)
            val bodyIdx = c.getColumnIndex(Telephony.Sms.BODY)
            var count = 0
            while (c.moveToNext() && count < limit.coerceIn(1, 20)) {
                val addr = if (addrIdx >= 0) c.getString(addrIdx) else "Unknown"
                val body = if (bodyIdx >= 0) c.getString(bodyIdx) else ""
                results.add("From $addr: ${body.take(140)}")
                count++
            }
        }
        return if (results.isEmpty()) {
            ToolResult(true, "No SMS messages found.")
        } else {
            ToolResult(true, results.joinToString("\n"))
        }
    }

    fun searchContacts(query: String): ToolResult {
        if (!hasPermission(Manifest.permission.READ_CONTACTS)) {
            return ToolResult(false, "READ_CONTACTS permission is required.")
        }
        val q = query.trim()
        val matches = mutableListOf<String>()
        val selection = if (q.isNotEmpty()) "${ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME} LIKE ?" else null
        val selectionArgs = if (q.isNotEmpty()) arrayOf("%$q%") else null

        val cursor = appContext.contentResolver.query(
            ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
            arrayOf(
                ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
                ContactsContract.CommonDataKinds.Phone.NUMBER
            ),
            selection,
            selectionArgs,
            "${ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME} ASC"
        )
        cursor?.use { c ->
            val nameIdx = c.getColumnIndex(ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME)
            val numIdx = c.getColumnIndex(ContactsContract.CommonDataKinds.Phone.NUMBER)
            while (c.moveToNext() && matches.size < 15) {
                val name = if (nameIdx >= 0) c.getString(nameIdx) else "Unknown"
                val num = if (numIdx >= 0) c.getString(numIdx) else ""
                matches.add("$name: $num")
            }
        }
        return if (matches.isEmpty()) {
            ToolResult(true, "No contacts found matching '$q'.")
        } else {
            ToolResult(true, matches.joinToString("\n"))
        }
    }

    fun getDeviceStatus(): ToolResult {
        val batteryIntent = appContext.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = batteryIntent?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = batteryIntent?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        val batteryPct = if (level >= 0 && scale > 0) (level * 100) / scale else -1
        val status = batteryIntent?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        val charging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
            status == BatteryManager.BATTERY_STATUS_FULL

        val am = appContext.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        val vol = am?.getStreamVolume(AudioManager.STREAM_MUSIC) ?: 0
        val maxVol = am?.getStreamMaxVolume(AudioManager.STREAM_MUSIC) ?: 1
        val volPct = (vol * 100) / maxVol.coerceAtLeast(1)

        val wifi = listWifi().output
        val acc = if (NexaAccessibilityService.isConnected()) "Enabled" else "Disabled"
        val pcStatus = "${NexaBus.gatewayStatus.value.label} (${NexaBus.gatewayStatusDetail.value})"

        val summary = buildString {
            appendLine("Battery: ${batteryPct}%${if (charging) " (Charging)" else ""}")
            appendLine(wifi)
            appendLine("Media Volume: $volPct%")
            appendLine("Accessibility Service: $acc")
            append("PC Gateway: $pcStatus")
        }
        return ToolResult(true, summary)
    }

    private fun getScreenTree(): ToolResult {
        val service = NexaAccessibilityService.instance
            ?: return ToolResult(false, "Nexa Accessibility Service is not enabled.")
        return ToolResult(true, service.getScreenTree())
    }

    private fun tapText(text: String, exact: Boolean): ToolResult {
        val service = NexaAccessibilityService.instance
            ?: return ToolResult(false, "Nexa Accessibility Service is not enabled.")
        if (text.isBlank()) return ToolResult(false, "Text to tap cannot be empty.")
        val ok = service.tapText(text, exact)
        return ToolResult(ok, if (ok) "Tapped '$text'." else "Could not find '$text' on screen.")
    }

    private fun tapCoords(x: Float, y: Float): ToolResult {
        val service = NexaAccessibilityService.instance
            ?: return ToolResult(false, "Nexa Accessibility Service is not enabled.")
        val ok = service.tapCoords(x, y)
        return ToolResult(ok, if (ok) "Tapped at ($x, $y)." else "Failed to tap at ($x, $y).")
    }

    private fun swipe(sx: Float, sy: Float, ex: Float, ey: Float, durationMs: Long): ToolResult {
        val service = NexaAccessibilityService.instance
            ?: return ToolResult(false, "Nexa Accessibility Service is not enabled.")
        val ok = service.swipe(sx, sy, ex, ey, durationMs)
        return ToolResult(ok, if (ok) "Swiped from ($sx,$sy) to ($ex,$ey)." else "Swipe failed.")
    }

    private fun scrollDirection(direction: String): ToolResult {
        val service = NexaAccessibilityService.instance
            ?: return ToolResult(false, "Nexa Accessibility Service is not enabled.")
        val ok = service.scrollDirection(direction)
        return ToolResult(ok, if (ok) "Scrolled $direction." else "Scroll '$direction' failed.")
    }

    private fun typeText(text: String, targetHint: String?, submit: Boolean): ToolResult {
        val service = NexaAccessibilityService.instance
            ?: return ToolResult(false, "Nexa Accessibility Service is not enabled.")
        val ok = service.typeText(text, targetHint, submit)
        return ToolResult(ok, if (ok) "Typed text." else "No editable field found on screen.")
    }

    private fun globalNav(action: String): ToolResult {
        val service = NexaAccessibilityService.instance
            ?: return ToolResult(false, "Nexa Accessibility Service is not enabled.")
        val ok = when (action) {
            "back" -> service.pressBack()
            "home" -> service.pressHome()
            "recents" -> service.pressRecents()
            else -> false
        }
        return ToolResult(ok, if (ok) "Pressed $action." else "Failed to press $action.")
    }

    private fun skipYouTubeAd(): ToolResult {
        val service = NexaAccessibilityService.instance
            ?: return ToolResult(false, "Nexa Accessibility Service is not enabled.")
        val ok = service.skipYouTubeAdNow()
        return ToolResult(ok, if (ok) "Skipped YouTube ad." else "No YouTube skip button visible.")
    }

    private fun resolvePhoneNumber(contactOrNumber: String): String? {
        val trimmed = contactOrNumber.trim()
        val digitsOnly = trimmed.filter { it.isDigit() || it == '+' }
        if (digitsOnly.count { it.isDigit() } >= 5 && trimmed.none { it.isLetter() }) {
            return digitsOnly
        }
        if (!hasPermission(Manifest.permission.READ_CONTACTS)) {
            return null
        }
        val cursor = appContext.contentResolver.query(
            ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
            arrayOf(ContactsContract.CommonDataKinds.Phone.NUMBER),
            "${ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME} LIKE ?",
            arrayOf("%$trimmed%"),
            null
        )
        cursor?.use { c ->
            if (c.moveToFirst()) {
                val idx = c.getColumnIndex(ContactsContract.CommonDataKinds.Phone.NUMBER)
                if (idx >= 0) return c.getString(idx)
            }
        }
        return null
    }

    private fun hasPermission(permission: String): Boolean {
        return ContextCompat.checkSelfPermission(appContext, permission) == PackageManager.PERMISSION_GRANTED
    }

    companion object {
        @Volatile
        private var flashlightOn = false
    }
}
