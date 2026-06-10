package com.campulse.app.campulse

import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var volumeClickCount = 0
    private var lastVolumeClickTime: Long = 0
    private val CLICK_THRESHOLD_MS: Long = 1000 // 3 clicks within 1 second

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (keyCode == KeyEvent.KEYCODE_VOLUME_DOWN || keyCode == KeyEvent.KEYCODE_VOLUME_UP) {
            val currentTime = System.currentTimeMillis()
            
            if (currentTime - lastVolumeClickTime > CLICK_THRESHOLD_MS) {
                volumeClickCount = 1
            } else {
                volumeClickCount++
            }
            lastVolumeClickTime = currentTime

            if (volumeClickCount >= 3) {
                // 3 rapid clicks detected! Trigger SOS.
                volumeClickCount = 0
                flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
                    MethodChannel(messenger, "com.campulse.emergency/trigger")
                        .invokeMethod("physicalButtonTrigger", null)
                }
            }
            // Allow normal volume changes to happen so phone functionality isn't broken
            return super.onKeyDown(keyCode, event)
        }
        return super.onKeyDown(keyCode, event)
    }
}
