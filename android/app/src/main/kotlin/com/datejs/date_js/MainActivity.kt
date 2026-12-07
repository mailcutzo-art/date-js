package com.datejs.date_js

import android.app.Activity
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.function.Consumer

/**
 * The only activity. Screen protection is on for the whole app, from the first frame:
 * FLAG_SECURE blocks screenshots and screen recording (they come out black) and blanks the
 * app-switcher thumbnail; overlays from other apps are hidden (tapjacking).
 *
 * Channels (see lib/core/security/device_security.dart):
 * - `melt/security` method `integrity`: what [DeviceIntegrity] found.
 * - `melt/security/events`: "screenshot" (Android 14+), "recording_started" /
 *   "recording_stopped" (Android 15+), so attempts can be reported.
 */
class MainActivity : FlutterActivity() {
    private var events: EventChannel.EventSink? = null
    private var screenshotCallback: Any? = null
    private var recordingCallback: Consumer<Int>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        window.setFlags(
            WindowManager.LayoutParams.FLAG_SECURE,
            WindowManager.LayoutParams.FLAG_SECURE,
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            window.setHideOverlayWindows(true)
        }
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "melt/security").setMethodCallHandler { call, result ->
            when (call.method) {
                "integrity" -> {
                    // File and socket checks stay off the main thread.
                    val context = applicationContext
                    Thread {
                        val found = DeviceIntegrity.check(context)
                        runOnUiThread { result.success(found) }
                    }.start()
                }
                else -> result.notImplemented()
            }
        }
        EventChannel(messenger, "melt/security/events").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                    events = sink
                }

                override fun onCancel(arguments: Any?) {
                    events = null
                }
            },
        )
    }

    override fun onStart() {
        super.onStart()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val callback = Activity.ScreenCaptureCallback { events?.success("screenshot") }
            registerScreenCaptureCallback(mainExecutor, callback)
            screenshotCallback = callback
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
            val callback = Consumer<Int> { state -> sendRecording(state) }
            val initial = windowManager.addScreenRecordingCallback(mainExecutor, callback)
            recordingCallback = callback
            if (initial == WindowManager.SCREEN_RECORDING_STATE_VISIBLE) sendRecording(initial)
        }
    }

    override fun onStop() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            (screenshotCallback as? Activity.ScreenCaptureCallback)?.let {
                unregisterScreenCaptureCallback(it)
            }
            screenshotCallback = null
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
            recordingCallback?.let { windowManager.removeScreenRecordingCallback(it) }
            recordingCallback = null
        }
        super.onStop()
    }

    private fun sendRecording(state: Int) {
        events?.success(
            if (state == WindowManager.SCREEN_RECORDING_STATE_VISIBLE) {
                "recording_started"
            } else {
                "recording_stopped"
            },
        )
    }
}
