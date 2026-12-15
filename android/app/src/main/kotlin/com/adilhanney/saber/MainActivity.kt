package com.adilhanney.saber

import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.view.Display
import android.view.InputDevice
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.Intent.FLAG_ACTIVITY_NEW_TASK

class MainActivity: FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        if (intent.getIntExtra("org.chromium.chrome.extra.TASK_ID", -1) == this.taskId) {
            this.finish()
            intent.addFlags(FLAG_ACTIVITY_NEW_TASK);
            startActivity(intent);
        }
        super.onCreate(savedInstanceState)

        WindowCompat.setDecorFitsSystemWindows(window, false)

        val windowInsetsController = WindowCompat.getInsetsController(window, window.decorView)
        windowInsetsController.isAppearanceLightNavigationBars = true

        requestHighestRefreshRate()
    }

    private val currentDisplay: Display?
        get() = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) display
            else @Suppress("DEPRECATION") windowManager.defaultDisplay

    /** Some devices keep apps at 60Hz unless they ask; lower latency matters for handwriting. */
    private fun requestHighestRefreshRate() {
        val display = currentDisplay ?: return
        val current = display.mode
        val best = display.supportedModes
            .filter { it.physicalWidth == current.physicalWidth && it.physicalHeight == current.physicalHeight }
            .maxByOrNull { it.refreshRate } ?: return
        window.attributes = window.attributes.also { it.preferredDisplayModeId = best.modeId }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "saber_pdf/pen_diagnostics")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "displayInfo" -> {
                        val display = currentDisplay
                        result.success(mapOf(
                            "refreshRate" to display?.refreshRate?.toDouble(),
                            "supportedRefreshRates" to display?.supportedModes?.map { it.refreshRate.toDouble() }?.distinct(),
                        ))
                    }
                    "inputDevices" -> result.success(InputDevice.getDeviceIds().toList().mapNotNull { id ->
                        val device = InputDevice.getDevice(id) ?: return@mapNotNull null
                        mapOf(
                            "id" to id,
                            "name" to device.name,
                            "isStylus" to device.supportsSource(InputDevice.SOURCE_STYLUS),
                            "hasVibrator" to device.vibrator.hasVibrator(),
                            "vibratorIds" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S)
                                device.vibratorManager.vibratorIds.toList() else emptyList<Int>(),
                        )
                    })
                    "vibrate" -> {
                        val device = InputDevice.getDevice(call.argument<Int>("deviceId") ?: -1)
                        if (device == null) {
                            result.success("device not found")
                        } else if (!device.vibrator.hasVibrator()) {
                            result.success("device reports no vibrator")
                        } else {
                            device.vibrator.vibrate(VibrationEffect.createOneShot(200, VibrationEffect.DEFAULT_AMPLITUDE))
                            result.success("vibrate sent")
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
