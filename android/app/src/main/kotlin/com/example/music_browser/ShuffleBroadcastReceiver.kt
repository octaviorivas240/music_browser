package com.example.music_browser

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

/**
 * Receives the custom "SHUFFLE_TOGGLE" broadcast sent by the notification action,
 * then forwards the event to Flutter via EventChannel.
 */
class ShuffleBroadcastReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_SHUFFLE = "com.example.music_browser.SHUFFLE_TOGGLE"
        // EventChannel stream sink, set from MainActivity
        var eventSink: EventChannel.EventSink? = null
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_SHUFFLE) {
            eventSink?.success("shuffle_toggle")
        }
    }
}
