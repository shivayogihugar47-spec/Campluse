package com.campulse.app.campulse

import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    
    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (keyCode == KeyEvent.KEYCODE_VOLUME_DOWN) {
            // Signal a silent tactical trigger to Flutter
            flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
                MethodChannel(messenger, "com.campulse.emergency/trigger")
                    .invokeMethod("physicalButtonTrigger", null)
            }
            return true // Consume the event to prevent volume UI from appearing
        }
        return super.onKeyDown(keyCode, event)
    }
}
