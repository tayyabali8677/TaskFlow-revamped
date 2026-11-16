package com.tayyabali.taskflow

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var blocker: BlockerChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // P15-T11: app blocking during a focus session (AndroidBlockerPlatform).
        blocker = BlockerChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        // P15-T10: "Open system settings" when the microphone was refused
        // for good (SherpaVoiceEngine.openSettings).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "taskflow/system")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openAppSettings" -> result.success(openAppSettings())
                    else -> result.notImplemented()
                }
            }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        blocker?.dispose()
        blocker = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun openAppSettings(): Boolean = try {
        startActivity(
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                .setData(Uri.fromParts("package", packageName, null))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        )
        true
    } catch (e: Exception) {
        false
    }
}
