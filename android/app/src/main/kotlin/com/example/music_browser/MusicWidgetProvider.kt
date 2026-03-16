package com.example.music_browser

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import com.example.music_browser.R

class MusicWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetIds: IntArray,
            widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.music_widget).apply {

                // Retrieve data saved from Flutter
                val title = widgetData.getString("title", "No Song Playing")
                val artist = widgetData.getString("artist", "Music Browser")
                val isPlaying = widgetData.getBoolean("isPlaying", false)

                setTextViewText(R.id.widget_title, title)
                setTextViewText(R.id.widget_artist, artist)

                // Update play/pause icon
                if (isPlaying) {
                    setImageViewResource(R.id.widget_btn_play_pause, android.R.drawable.ic_media_pause)
                } else {
                    setImageViewResource(R.id.widget_btn_play_pause, android.R.drawable.ic_media_play)
                }

                // Add button click listeners to trigger Flutter callbacks
                // Action 'play_pause', 'next', 'previous'
                setOnClickPendingIntent(
                    R.id.widget_btn_play_pause,
                    es.antonborri.home_widget.HomeWidgetBackgroundIntent.getBroadcast(
                        context,
                        Uri.parse("musicWidget://play_pause")
                    )
                )

                setOnClickPendingIntent(
                    R.id.widget_btn_next,
                    es.antonborri.home_widget.HomeWidgetBackgroundIntent.getBroadcast(
                        context,
                        Uri.parse("musicWidget://next")
                    )
                )

                setOnClickPendingIntent(
                    R.id.widget_btn_previous,
                    es.antonborri.home_widget.HomeWidgetBackgroundIntent.getBroadcast(
                        context,
                        Uri.parse("musicWidget://previous")
                    )
                )
            }

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
