package com.example.namaz_vakti

import android.content.Context
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews

/** RemoteViews helpers shared by both home-screen widgets (ADR 0007). */
object WidgetViews {
    fun dotFor(state: WidgetPrayers.PrayerState): Int = when (state) {
        WidgetPrayers.PrayerState.PASSED -> R.drawable.widget_dot_passed
        WidgetPrayers.PrayerState.NEXT -> R.drawable.widget_dot_next
        WidgetPrayers.PrayerState.UPCOMING -> R.drawable.widget_dot_upcoming
    }

    /**
     * Text colour from a resource. On Android 12+ the launcher resolves it
     * when it applies the views, so a day/night switch between two updates
     * still gets the right colour.
     */
    fun setTextColorRes(views: RemoteViews, context: Context, viewId: Int, colorRes: Int) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            views.setColorStateList(viewId, "setTextColor", colorRes)
        } else {
            views.setTextColor(viewId, context.getColor(colorRes))
        }
    }

    /** Starts a native countdown to [targetMillis], drawn by the launcher. */
    fun startCountdown(views: RemoteViews, viewId: Int, targetMillis: Long) {
        val remaining = targetMillis - System.currentTimeMillis()
        views.setChronometer(viewId, SystemClock.elapsedRealtime() + remaining, null, true)
        views.setChronometerCountDown(viewId, true)
    }
}
