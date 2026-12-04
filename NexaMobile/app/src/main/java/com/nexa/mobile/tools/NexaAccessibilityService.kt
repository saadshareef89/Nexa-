package com.nexa.mobile.tools

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Path
import android.graphics.Rect
import android.os.Build
import android.os.Bundle
import android.view.Display
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull
import java.io.File
import java.io.FileOutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors

data class CapturedNotification(
    val packageName: String,
    val title: String,
    val text: String,
    val timestamp: Long
)

enum class PendingWhatsAppType {
    SEND_MESSAGE,
    VOICE_CALL,
    VIDEO_CALL
}

data class PendingWhatsAppAction(
    val type: PendingWhatsAppType,
    val message: String = "",
    val createdAt: Long = System.currentTimeMillis(),
    val timeoutMs: Long = 15_000L
)

class NexaAccessibilityService : AccessibilityService() {

    private var lastAdSkipAt: Long = 0L
    private var lastWhatsAppActionAt: Long = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
    }

    override fun onUnbind(intent: android.content.Intent?): Boolean {
        if (instance === this) {
            instance = null
        }
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        if (instance === this) {
            instance = null
        }
        super.onDestroy()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null || !com.nexa.mobile.core.NexaSettingsStore.get(this).current.advancedAccessibility) return

        // 1. Capture notifications for read_notifications tool
        if (event.eventType == AccessibilityEvent.TYPE_NOTIFICATION_STATE_CHANGED) {
            captureNotification(event)
        }

        val pkg = event.packageName?.toString().orEmpty()

        // 2. Auto-skip YouTube ads when YouTube is active
        if (autoSkipYouTubeAds && pkg == PKG_YOUTUBE) {
            val now = System.currentTimeMillis()
            if (now - lastAdSkipAt > 1200L) {
                if (trySkipYouTubeAd()) {
                    lastAdSkipAt = now
                }
            }
        }

        // 3. Handle pending WhatsApp auto-send or auto-call
        val pending = pendingWhatsAppAction
        if (pending != null && (pkg == PKG_WHATSAPP || pkg == PKG_WHATSAPP_BUSINESS)) {
            val now = System.currentTimeMillis()
            if (now - pending.createdAt > pending.timeoutMs) {
                pendingWhatsAppAction = null
            } else if (now - lastWhatsAppActionAt > 800L) {
                if (handlePendingWhatsApp(pending)) {
                    lastWhatsAppActionAt = now
                }
            }
        }
    }

    override fun onInterrupt() {
        // No-op
    }

    private fun captureNotification(event: AccessibilityEvent) {
        val pkg = event.packageName?.toString() ?: "unknown"
        val texts = event.text?.mapNotNull { it?.toString()?.trim() }?.filter { it.isNotEmpty() }.orEmpty()
        val parcel = event.parcelableData
        var title = ""
        var body = texts.joinToString(" | ")

        if (parcel is android.app.Notification) {
            val extras = parcel.extras
            title = extras?.getCharSequence(android.app.Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
            val bigText = extras?.getCharSequence(android.app.Notification.EXTRA_BIG_TEXT)?.toString()?.trim()
            val normalText = extras?.getCharSequence(android.app.Notification.EXTRA_TEXT)?.toString()?.trim()
            val bestBody = bigText?.takeIf { it.isNotEmpty() } ?: normalText.orEmpty()
            if (bestBody.isNotEmpty()) {
                body = bestBody
            }
        }

        if (title.isEmpty() && body.isEmpty()) return

        synchronized(recentNotifications) {
            recentNotifications.addLast(
                CapturedNotification(
                    packageName = pkg,
                    title = title,
                    text = body,
                    timestamp = System.currentTimeMillis()
                )
            )
            while (recentNotifications.size > MAX_NOTIFICATIONS) {
                recentNotifications.removeFirst()
            }
        }
    }

    private fun trySkipYouTubeAd(): Boolean {
        val root = rootInActiveWindow ?: return false
        val skipIds = listOf(
            "com.google.android.youtube:id/skip_ad_button",
            "com.google.android.youtube:id/skip_ad_button_text",
            "com.google.android.youtube:id/modern_skip_ad_text"
        )
        for (id in skipIds) {
            val nodes = root.findAccessibilityNodeInfosByViewId(id)
            if (!nodes.isNullOrEmpty()) {
                for (node in nodes) {
                    if (node.isVisibleToUser && clickNodeOrParent(node)) {
                        return true
                    }
                }
            }
        }
        val skipTexts = listOf("Skip", "Skip Ad", "Skip ads")
        for (label in skipTexts) {
            val matches = root.findAccessibilityNodeInfosByText(label)
            if (!matches.isNullOrEmpty()) {
                for (node in matches) {
                    val txt = node.text?.toString()?.trim().orEmpty()
                    val desc = node.contentDescription?.toString()?.trim().orEmpty()
                    if (node.isVisibleToUser &&
                        (txt.equals(label, ignoreCase = true) || desc.equals(label, ignoreCase = true))
                    ) {
                        if (clickNodeOrParent(node)) return true
                    }
                }
            }
        }
        return false
    }

    private fun handlePendingWhatsApp(pending: PendingWhatsAppAction): Boolean {
        val root = rootInActiveWindow ?: return false
        return when (pending.type) {
            PendingWhatsAppType.SEND_MESSAGE -> {
                val sendIds = listOf(
                    "com.whatsapp:id/send",
                    "com.whatsapp.w4b:id/send"
                )
                for (id in sendIds) {
                    val nodes = root.findAccessibilityNodeInfosByViewId(id)
                    if (!nodes.isNullOrEmpty()) {
                        for (node in nodes) {
                            if (node.isVisibleToUser && clickNodeOrParent(node)) {
                                pendingWhatsAppAction = null
                                return true
                            }
                        }
                    }
                }
                val byDesc = findNodeByDescription(root, "Send")
                if (byDesc != null && clickNodeOrParent(byDesc)) {
                    pendingWhatsAppAction = null
                    return true
                }
                false
            }
            PendingWhatsAppType.VOICE_CALL, PendingWhatsAppType.VIDEO_CALL -> {
                val targetLabel = if (pending.type == PendingWhatsAppType.VIDEO_CALL) {
                    "Video call"
                } else {
                    "Voice call"
                }
                val callIds = if (pending.type == PendingWhatsAppType.VIDEO_CALL) {
                    listOf("com.whatsapp:id/menuitem_video_call", "com.whatsapp.w4b:id/menuitem_video_call")
                } else {
                    listOf("com.whatsapp:id/menuitem_call", "com.whatsapp.w4b:id/menuitem_call")
                }
                for (id in callIds) {
                    val nodes = root.findAccessibilityNodeInfosByViewId(id)
                    if (!nodes.isNullOrEmpty()) {
                        for (node in nodes) {
                            if (node.isVisibleToUser && clickNodeOrParent(node)) {
                                pendingWhatsAppAction = null
                                return true
                            }
                        }
                    }
                }
                val byDesc = findNodeByDescription(root, targetLabel)
                    ?: findNodeByDescription(root, "Call")
                if (byDesc != null && clickNodeOrParent(byDesc)) {
                    pendingWhatsAppAction = null
                    return true
                }
                false
            }
        }
    }

    fun getScreenTree(maxDepth: Int = 12, maxNodes: Int = 140): String {
        val root = rootInActiveWindow ?: return "No active window available."
        val sb = StringBuilder()
        var count = 0

        fun traverse(node: AccessibilityNodeInfo?, depth: Int) {
            if (node == null || depth > maxDepth || count >= maxNodes) return
            val text = node.text?.toString()?.trim().orEmpty()
            val desc = node.contentDescription?.toString()?.trim().orEmpty()
            val viewId = node.viewIdResourceName?.substringAfterLast('/')?.trim().orEmpty()
            val isActionable = node.isClickable || node.isEditable || node.isCheckable || node.isScrollable

            if (node.isVisibleToUser && (text.isNotEmpty() || desc.isNotEmpty() || isActionable)) {
                val rect = Rect()
                node.getBoundsInScreen(rect)
                val cx = rect.centerX()
                val cy = rect.centerY()
                val cls = node.className?.toString()?.substringAfterLast('.') ?: "View"
                val flags = buildList {
                    if (node.isClickable) add("click")
                    if (node.isEditable) add("edit")
                    if (node.isScrollable) add("scroll")
                    if (node.isFocused) add("focused")
                }.joinToString(",")

                sb.append("  ".repeat(depth.coerceAtMost(6)))
                sb.append("[$cls]")
                if (text.isNotEmpty()) sb.append(" text=\"${text.take(80)}\"")
                if (desc.isNotEmpty() && desc != text) sb.append(" desc=\"${desc.take(60)}\"")
                if (viewId.isNotEmpty()) sb.append(" id=$viewId")
                if (flags.isNotEmpty()) sb.append(" ($flags)")
                sb.append(" @($cx,$cy)\n")
                count++
            }

            for (i in 0 until node.childCount) {
                if (count >= maxNodes) break
                traverse(node.getChild(i), depth + 1)
            }
        }

        val pkg = root.packageName?.toString() ?: "unknown"
        sb.append("Active package: $pkg\n")
        traverse(root, 0)
        return sb.toString().trim()
    }

    fun tapText(query: String, exact: Boolean = false): Boolean {
        val root = rootInActiveWindow ?: return false
        val target = query.trim()
        if (target.isEmpty()) return false

        val matches = root.findAccessibilityNodeInfosByText(target).orEmpty()
        for (node in matches) {
            if (!node.isVisibleToUser) continue
            val text = node.text?.toString()?.trim().orEmpty()
            val desc = node.contentDescription?.toString()?.trim().orEmpty()
            val hit = if (exact) {
                text.equals(target, ignoreCase = true) || desc.equals(target, ignoreCase = true)
            } else {
                text.contains(target, ignoreCase = true) || desc.contains(target, ignoreCase = true)
            }
            if (hit) {
                if (clickNodeOrParent(node)) return true
                val rect = Rect()
                node.getBoundsInScreen(rect)
                if (!rect.isEmpty && tapCoords(rect.centerX().toFloat(), rect.centerY().toFloat())) {
                    return true
                }
            }
        }

        val descMatch = findNodeByDescription(root, target, exact)
        if (descMatch != null) {
            if (clickNodeOrParent(descMatch)) return true
            val rect = Rect()
            descMatch.getBoundsInScreen(rect)
            if (!rect.isEmpty) {
                return tapCoords(rect.centerX().toFloat(), rect.centerY().toFloat())
            }
        }
        return false
    }

    fun tapCoords(x: Float, y: Float): Boolean {
        val path = Path().apply { moveTo(x, y) }
        val stroke = GestureDescription.StrokeDescription(path, 0L, 60L)
        val gesture = GestureDescription.Builder().addStroke(stroke).build()
        return dispatchGesture(gesture, null, null)
    }

    fun swipe(
        startX: Float,
        startY: Float,
        endX: Float,
        endY: Float,
        durationMs: Long = 320L
    ): Boolean {
        val path = Path().apply {
            moveTo(startX, startY)
            lineTo(endX, endY)
        }
        val stroke = GestureDescription.StrokeDescription(path, 0L, durationMs.coerceIn(80L, 2000L))
        val gesture = GestureDescription.Builder().addStroke(stroke).build()
        return dispatchGesture(gesture, null, null)
    }

    fun scrollDirection(direction: String): Boolean {
        val metrics = resources.displayMetrics
        val w = metrics.widthPixels.toFloat()
        val h = metrics.heightPixels.toFloat()
        return when (direction.lowercase(Locale.ROOT).trim()) {
            "down" -> swipe(w * 0.5f, h * 0.72f, w * 0.5f, h * 0.28f)
            "up" -> swipe(w * 0.5f, h * 0.28f, w * 0.5f, h * 0.72f)
            "left" -> swipe(w * 0.80f, h * 0.5f, w * 0.20f, h * 0.5f)
            "right" -> swipe(w * 0.20f, h * 0.5f, w * 0.80f, h * 0.5f)
            else -> false
        }
    }

    fun typeText(text: String, targetHint: String? = null, submit: Boolean = false): Boolean {
        val root = rootInActiveWindow ?: return false
        var targetNode: AccessibilityNodeInfo? = null

        if (!targetHint.isNullOrBlank()) {
            val candidates = root.findAccessibilityNodeInfosByText(targetHint).orEmpty()
            targetNode = candidates.firstOrNull { it.isEditable && it.isVisibleToUser }
                ?: findEditableNode(root, targetHint)
        }
        if (targetNode == null) {
            targetNode = root.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)?.takeIf { it.isEditable }
                ?: findEditableNode(root, null)
        }
        if (targetNode == null) return false

        targetNode.performAction(AccessibilityNodeInfo.ACTION_FOCUS)
        val args = Bundle().apply {
            putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, text)
        }
        val setOk = targetNode.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)

        if (setOk && submit) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                targetNode.performAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_IME_ENTER.id)
            }
        }
        return setOk
    }

    fun pressBack(): Boolean = performGlobalAction(GLOBAL_ACTION_BACK)

    fun pressHome(): Boolean = performGlobalAction(GLOBAL_ACTION_HOME)

    fun pressRecents(): Boolean = performGlobalAction(GLOBAL_ACTION_RECENTS)

    fun openNotificationsShade(): Boolean = performGlobalAction(GLOBAL_ACTION_NOTIFICATIONS)

    fun skipYouTubeAdNow(): Boolean = trySkipYouTubeAd()

    suspend fun takeScreenshotToFile(context: Context): String? {
        return if (Build.VERSION.SDK_INT >= 30) takeScreenshotApi30(context) else null
    }

    @androidx.annotation.RequiresApi(30)
    private suspend fun takeScreenshotApi30(context: Context): String? {
        val deferred = CompletableDeferred<String?>()
        val executor = Executors.newSingleThreadExecutor()
        try {
            takeScreenshot(
                Display.DEFAULT_DISPLAY,
                executor,
                object : TakeScreenshotCallback {
                    override fun onSuccess(screenshot: ScreenshotResult) {
                        try {
                            val hwBuffer = screenshot.hardwareBuffer
                            val colorSpace = screenshot.colorSpace
                            val hwBitmap = Bitmap.wrapHardwareBuffer(hwBuffer, colorSpace)
                            val softBitmap = hwBitmap?.copy(Bitmap.Config.ARGB_8888, false)
                            hwBitmap?.recycle()
                            hwBuffer.close()
                            if (softBitmap == null) {
                                deferred.complete(null)
                                return
                            }
                            val file = File(
                                context.cacheDir,
                                "nexa_screen_${System.currentTimeMillis()}.png"
                            )
                            FileOutputStream(file).use { out ->
                                softBitmap.compress(Bitmap.CompressFormat.PNG, 95, out)
                            }
                            softBitmap.recycle()
                            deferred.complete(file.absolutePath)
                        } catch (_: Throwable) {
                            deferred.complete(null)
                        }
                    }

                    override fun onFailure(errorCode: Int) {
                        deferred.complete(null)
                    }
                }
            )
            return withContext(Dispatchers.IO) {
                withTimeoutOrNull(5000L) { deferred.await() }
            }
        } finally {
            executor.shutdown()
        }
    }

    private fun clickNodeOrParent(node: AccessibilityNodeInfo?): Boolean {
        var current = node
        var depth = 0
        while (current != null && depth < 6) {
            if (current.isClickable && current.isEnabled) {
                if (current.performAction(AccessibilityNodeInfo.ACTION_CLICK)) {
                    return true
                }
            }
            current = current.parent
            depth++
        }
        return false
    }

    private fun findNodeByDescription(
        root: AccessibilityNodeInfo,
        query: String,
        exact: Boolean = false
    ): AccessibilityNodeInfo? {
        val queue = ArrayDeque<AccessibilityNodeInfo>()
        queue.add(root)
        var visited = 0
        while (queue.isNotEmpty() && visited < 250) {
            val node = queue.removeFirst()
            visited++
            val desc = node.contentDescription?.toString()?.trim().orEmpty()
            if (node.isVisibleToUser && desc.isNotEmpty()) {
                val hit = if (exact) {
                    desc.equals(query, ignoreCase = true)
                } else {
                    desc.contains(query, ignoreCase = true)
                }
                if (hit) return node
            }
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { queue.addLast(it) }
            }
        }
        return null
    }

    private fun findEditableNode(
        root: AccessibilityNodeInfo,
        hintQuery: String?
    ): AccessibilityNodeInfo? {
        val queue = ArrayDeque<AccessibilityNodeInfo>()
        queue.add(root)
        var visited = 0
        while (queue.isNotEmpty() && visited < 250) {
            val node = queue.removeFirst()
            visited++
            if (node.isVisibleToUser && node.isEditable) {
                if (hintQuery.isNullOrBlank()) return node
                val hint = node.hintText?.toString().orEmpty()
                val text = node.text?.toString().orEmpty()
                val desc = node.contentDescription?.toString().orEmpty()
                if (hint.contains(hintQuery, ignoreCase = true) ||
                    text.contains(hintQuery, ignoreCase = true) ||
                    desc.contains(hintQuery, ignoreCase = true)
                ) {
                    return node
                }
            }
            for (i in 0 until node.childCount) {
                node.getChild(i)?.let { queue.addLast(it) }
            }
        }
        return null
    }

    companion object {
        private const val PKG_YOUTUBE = "com.google.android.youtube"
        private const val PKG_WHATSAPP = "com.whatsapp"
        private const val PKG_WHATSAPP_BUSINESS = "com.whatsapp.w4b"
        private const val MAX_NOTIFICATIONS = 30

        @Volatile
        var instance: NexaAccessibilityService? = null
            private set

        @Volatile
        var autoSkipYouTubeAds: Boolean = false

        @Volatile
        var pendingWhatsAppAction: PendingWhatsAppAction? = null

        private val recentNotifications = ArrayDeque<CapturedNotification>()

        fun isConnected(): Boolean = instance?.let { com.nexa.mobile.core.NexaSettingsStore.get(it).current.advancedAccessibility } == true

        fun getRecentNotifications(limit: Int = 10): List<CapturedNotification> {
            synchronized(recentNotifications) {
                return recentNotifications.toList().takeLast(limit.coerceIn(1, MAX_NOTIFICATIONS)).reversed()
            }
        }

        fun formatRecentNotifications(limit: Int = 10): String {
            val items = getRecentNotifications(limit)
            if (items.isEmpty()) return "No recent notifications captured."
            val fmt = SimpleDateFormat("HH:mm", Locale.getDefault())
            return items.joinToString("\n") { item ->
                val time = fmt.format(Date(item.timestamp))
                val app = item.packageName.substringAfterLast('.')
                val header = if (item.title.isNotEmpty()) "${item.title}: " else ""
                "[$time][$app] $header${item.text}"
            }
        }
    }
}
