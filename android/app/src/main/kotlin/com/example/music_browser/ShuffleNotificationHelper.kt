package com.example.music_browser

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat

/**
 * Helper that patches the existing media notification to include a Shuffle toggle button.
 * Called from MainActivity when the audio service updates the notification.
 *
 * NOTE: just_audio_background controls the full notification. This class provides
 * a utility to build a standalone companion notification panel when direct patching
 * is not available through the package API.
 *
 * For the actual shuffle action, we rely on:
 *   1. ShuffleBroadcastReceiver → catches the broadcast intent
 *   2. EventChannel → relays it to Flutter
 *   3. AudioProvider → calls toggleShuffle()
 */
object ShuffleNotificationHelper {

    private const val CHANNEL_ID = "audvex_shuffle_extra"

    /** Creates the notification channel required for Android O+ */
    fun createChannel(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Audvex Extended Controls",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Extra media controls (shuffle)"
                setShowBadge(false)
            }
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(channel)
        }
    }

    /** Returns a PendingIntent that fires SHUFFLE_TOGGLE broadcast. */
    fun buildShufflePendingIntent(context: Context): PendingIntent {
        val intent = Intent(ShuffleBroadcastReceiver.ACTION_SHUFFLE).apply {
            setPackage(context.packageName)
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(context, 0, intent, flags)
    }
}
