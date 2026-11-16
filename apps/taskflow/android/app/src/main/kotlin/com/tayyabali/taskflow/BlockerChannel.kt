package com.tayyabali.taskflow

import android.app.Activity
import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * App blocking during a focus session (S-50, P15-T11, decision D-14).
 *
 * The Dart side is AndroidBlockerPlatform. While started, a handler on the
 * main looper asks UsageStatsManager about once a second which app came to
 * the front last; when it is on the block list (and not on the allow list,
 * not TaskFlow, not inside an override), a full-screen notice is drawn over
 * it with one button back to TaskFlow. It needs usage access and "display
 * over other apps", both granted by the person in system settings.
 *
 * Limits, said on the screen too: it runs only while TaskFlow's process is
 * alive (the focus timer's foreground service keeps it alive during a
 * session); it reacts within about a second, so a blocked app may show for a
 * moment; it cannot block websites; and the person can always revoke either
 * permission or force-stop TaskFlow.
 */
class BlockerChannel(private val activity: Activity, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, "taskflow/blocker")
    private val context: Context = activity.applicationContext
    private val handler = Handler(Looper.getMainLooper())
    private var block: Set<String> = emptySet()
    private var allow: Set<String> = emptySet()
    private var title = "TaskFlow"
    private var body = ""
    private var back = "TaskFlow"
    private var running = false
    private var overrideUntil = 0L
    private var overrideOnce = false
    private var letThrough: String? = null
    private var overlay: View? = null

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "capabilities" -> result.success(
                mapOf("usageAccess" to hasUsageAccess(), "overlay" to canOverlay())
            )
            "openSettings" -> result.success(openSettings(call.argument<String>("permission")))
            "apps" -> result.success(launchableApps())
            "start" -> {
                // Patterns arrive lower-cased (AppMatcher.normalize).
                block = (call.argument<List<String>>("block") ?: emptyList())
                    .map { it.lowercase() }.toSet()
                allow = (call.argument<List<String>>("allow") ?: emptyList())
                    .map { it.lowercase() }.toSet()
                call.argument<String>("title")?.let { title = it }
                call.argument<String>("body")?.let { body = it }
                call.argument<String>("back")?.let { back = it }
                result.success(start())
            }
            "override" -> {
                overrideUntil = call.argument<Number>("until")?.toLong() ?: 0L
                overrideOnce = call.argument<Boolean>("once") ?: false
                letThrough = null
                if (overrideUntil > 0L || overrideOnce) hideOverlay()
                result.success(null)
            }
            "stop" -> {
                stop()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun hasUsageAccess(): Boolean {
        val ops = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        @Suppress("DEPRECATION")
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ops.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName
            )
        } else {
            ops.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun canOverlay(): Boolean = Settings.canDrawOverlays(context)

    private fun openSettings(permission: String?): Boolean = try {
        val intent = when (permission) {
            "usageAccess" -> Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
            "drawOverApps" -> Intent(
                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:" + context.packageName)
            )
            else -> null
        }
        if (intent == null) {
            false
        } else {
            activity.startActivity(intent)
            true
        }
    } catch (e: Exception) {
        false
    }

    private fun launchableApps(): List<Map<String, String>> {
        val pm = context.packageManager
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        @Suppress("DEPRECATION")
        val activities = pm.queryIntentActivities(launcher, 0)
        val seen = HashSet<String>()
        val out = ArrayList<Map<String, String>>()
        for (info in activities) {
            val pkg = info.activityInfo?.packageName ?: continue
            if (pkg == context.packageName || !seen.add(pkg)) continue
            out.add(mapOf("package" to pkg, "label" to info.loadLabel(pm).toString()))
        }
        return out
    }

    private fun start(): Boolean {
        if (!hasUsageAccess() || !canOverlay() || block.isEmpty()) {
            stop()
            return false
        }
        if (!running) {
            running = true
            handler.post(tick)
        }
        return true
    }

    private fun stop() {
        running = false
        handler.removeCallbacks(tick)
        overrideUntil = 0L
        overrideOnce = false
        letThrough = null
        hideOverlay()
    }

    private val tick = object : Runnable {
        override fun run() {
            if (!running) return
            try {
                check()
            } catch (e: Exception) {
                // A failed look this second; try again next second.
            }
            handler.postDelayed(this, 1000L)
        }
    }

    private fun foregroundPackage(): String? {
        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val now = System.currentTimeMillis()
        val events = usm.queryEvents(now - 60_000L, now)
        val event = UsageEvents.Event()
        var last: String? = null
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            @Suppress("DEPRECATION")
            val front = event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND ||
                (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
                    event.eventType == UsageEvents.Event.ACTIVITY_RESUMED)
            if (front) last = event.packageName
        }
        return last
    }

    private fun check() {
        val front = foregroundPackage()?.lowercase() ?: return
        val blocked = front != context.packageName.lowercase() &&
            front in block && front !in allow
        if (!blocked) {
            if (letThrough != null && front != letThrough) {
                // "Unlock once" ends when the person leaves the app it let in.
                letThrough = null
                overrideOnce = false
            }
            hideOverlay()
            return
        }
        if (System.currentTimeMillis() < overrideUntil) {
            hideOverlay()
            return
        }
        if (overrideOnce || front == letThrough) {
            letThrough = front
            hideOverlay()
            return
        }
        showOverlay()
    }

    private fun showOverlay() {
        if (overlay != null || !canOverlay()) return
        val wm = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        val box = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(64, 64, 64, 64)
            setBackgroundColor(0xF2101A14.toInt())
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_YES
        }
        box.addView(TextView(context).apply {
            text = title
            textSize = 24f
            setTextColor(0xFFFFFFFF.toInt())
            gravity = Gravity.CENTER
        })
        box.addView(TextView(context).apply {
            text = body
            textSize = 16f
            setTextColor(0xFFE6E6E6.toInt())
            gravity = Gravity.CENTER
            setPadding(0, 24, 0, 48)
        })
        box.addView(Button(context).apply {
            text = back
            minHeight = 144
            setOnClickListener { backToApp() }
        })
        @Suppress("DEPRECATION")
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            WindowManager.LayoutParams.TYPE_PHONE
        }
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            type,
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        )
        try {
            wm.addView(box, params)
            overlay = box
        } catch (e: Exception) {
            overlay = null
        }
    }

    private fun hideOverlay() {
        val view = overlay ?: return
        overlay = null
        try {
            (context.getSystemService(Context.WINDOW_SERVICE) as WindowManager).removeView(view)
        } catch (e: Exception) {
            // Already gone.
        }
    }

    private fun backToApp() {
        hideOverlay()
        val intent = Intent(context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
        context.startActivity(intent)
    }

    fun dispose() {
        stop()
        channel.setMethodCallHandler(null)
    }
}
