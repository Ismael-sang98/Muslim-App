package com.example.namaz_vakti

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * 3×3 widget (ADR 0007): the day's six prayers on a timeline. Passed
 * prayers fade; the next prayer of today sits on an orange pill with its
 * live countdown. Values are written from Flutter via home_widget.
 */
class PrayerTimesWidgetProvider : HomeWidgetProvider() {
    private data class Row(val row: Int, val dot: Int, val name: Int, val countdown: Int, val time: Int)

    private val rows = mapOf(
        "imsak" to Row(R.id.row_imsak, R.id.dot_imsak, R.id.name_imsak, R.id.cd_imsak, R.id.time_imsak),
        "gunes" to Row(R.id.row_gunes, R.id.dot_gunes, R.id.name_gunes, R.id.cd_gunes, R.id.time_gunes),
        "ogle" to Row(R.id.row_ogle, R.id.dot_ogle, R.id.name_ogle, R.id.cd_ogle, R.id.time_ogle),
        "ikindi" to Row(R.id.row_ikindi, R.id.dot_ikindi, R.id.name_ikindi, R.id.cd_ikindi, R.id.time_ikindi),
        "aksam" to Row(R.id.row_aksam, R.id.dot_aksam, R.id.name_aksam, R.id.cd_aksam, R.id.time_aksam),
        "yatsi" to Row(R.id.row_yatsi, R.id.dot_yatsi, R.id.name_yatsi, R.id.cd_yatsi, R.id.time_yatsi),
    )

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val today = WidgetPrayers.todaySchedule(widgetData)
        val next = WidgetPrayers.nextPrayer(widgetData)
        val states = WidgetPrayers.todayStates(widgetData)

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.prayer_times_widget)
            views.setTextViewText(R.id.pt_date, WidgetPrayers.formattedTodayDate(widgetData))
            views.setTextViewText(R.id.pt_city, widgetData.getString("city", ""))

            for ((key, ids) in rows) {
                val state = states[key] ?: WidgetPrayers.PrayerState.UPCOMING
                views.setTextViewText(ids.name, widgetData.getString("p_${key}_name", key))
                views.setTextViewText(ids.time, today?.times?.get(key) ?: "--:--")
                views.setImageViewResource(ids.dot, WidgetViews.dotFor(state))
                val (nameColor, timeColor) = when (state) {
                    WidgetPrayers.PrayerState.NEXT -> R.color.widget_next to R.color.widget_next
                    WidgetPrayers.PrayerState.PASSED -> R.color.widget_text_passed to R.color.widget_text_passed
                    WidgetPrayers.PrayerState.UPCOMING -> R.color.widget_text_secondary to R.color.widget_text
                }
                WidgetViews.setTextColorRes(views, context, ids.name, nameColor)
                WidgetViews.setTextColorRes(views, context, ids.time, timeColor)
                val isNext = state == WidgetPrayers.PrayerState.NEXT && next != null
                views.setInt(
                    ids.row,
                    "setBackgroundResource",
                    if (isNext) R.drawable.widget_next_pill else 0,
                )
                if (isNext && next != null) {
                    views.setViewVisibility(ids.countdown, View.VISIBLE)
                    WidgetViews.startCountdown(views, ids.countdown, next.scheduledAtMillis)
                } else {
                    views.setViewVisibility(ids.countdown, View.GONE)
                }
            }

            views.setOnClickPendingIntent(
                R.id.pt_root,
                HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
            )
            appWidgetManager.updateAppWidget(widgetId, views)
        }

        PrayerWidgetUpdateScheduler.schedule(context, widgetData)
    }
}
