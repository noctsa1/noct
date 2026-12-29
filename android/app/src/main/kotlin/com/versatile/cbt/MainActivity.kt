package com.versatile.cbt

import android.os.Build
import android.app.Activity
import android.view.MotionEvent
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    // System bars stay visible by default. ExamPage alone toggles immersiveSticky.

    private val securityChannelName = "versatile_cbt/security"
    private var securityChannel: MethodChannel? = null
    private var screenCaptureCallback: Activity.ScreenCaptureCallback? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        securityChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, securityChannelName)
        securityChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "get_device_info" -> result.success(
                    mapOf(
                        "manufacturer" to Build.MANUFACTURER,
                        "model" to Build.MODEL,
                        "device" to Build.DEVICE,
                        "brand" to Build.BRAND,
                        "androidRelease" to Build.VERSION.RELEASE,
                        "sdkInt" to Build.VERSION.SDK_INT
                    )
                )
                else -> result.notImplemented()
            }
        }
    }


    override fun onStart() {
        super.onStart()
        if (Build.VERSION.SDK_INT >= 34 && screenCaptureCallback == null) {
            val callback = Activity.ScreenCaptureCallback {
                securityChannel?.invokeMethod("screen_capture_detected", null)
            }
            try {
                registerScreenCaptureCallback(mainExecutor, callback)
                screenCaptureCallback = callback
            } catch (_: SecurityException) {
                // Deteksi screenshot adalah fitur tambahan. Jika perangkat atau
                // instalasi tidak memberikan izin, aplikasi tetap harus berjalan.
                securityChannel?.invokeMethod("screen_capture_unavailable", null)
            }
        }
    }

    override fun onStop() {
        if (Build.VERSION.SDK_INT >= 34) {
            screenCaptureCallback?.let { callback ->
                try {
                    unregisterScreenCaptureCallback(callback)
                } catch (_: SecurityException) {
                    // Jangan biarkan kegagalan unregister menghentikan aplikasi.
                } finally {
                    screenCaptureCallback = null
                }
            }
        }
        super.onStop()
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        val fullyObscured = (event.flags and MotionEvent.FLAG_WINDOW_IS_OBSCURED) != 0
        val partiallyObscured = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            (event.flags and MotionEvent.FLAG_WINDOW_IS_PARTIALLY_OBSCURED) != 0
        } else false
        if (fullyObscured || partiallyObscured) {
            securityChannel?.invokeMethod(
                "overlay_touch_detected",
                mapOf("fullyObscured" to fullyObscured, "partiallyObscured" to partiallyObscured)
            )
        }
        return super.dispatchTouchEvent(event)
    }
}
