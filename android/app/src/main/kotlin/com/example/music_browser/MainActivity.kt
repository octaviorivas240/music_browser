package com.example.music_browser

import android.content.IntentFilter
import android.os.Build
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

class MainActivity : AudioServiceActivity() {
    private val shuffleReceiver = ShuffleBroadcastReceiver()
    private var eventSink: EventChannel.EventSink? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Set up EventChannel to stream shuffle events to Flutter
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "audvex/shuffle_channel")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                    eventSink = sink
                    ShuffleBroadcastReceiver.eventSink = sink
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                    ShuffleBroadcastReceiver.eventSink = null
                }
            })

        // Register the BroadcastReceiver for the shuffle action
        val filter = IntentFilter(ShuffleBroadcastReceiver.ACTION_SHUFFLE)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(shuffleReceiver, filter, RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(shuffleReceiver, filter)
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        try { unregisterReceiver(shuffleReceiver) } catch (_: Exception) {}
    }
}
