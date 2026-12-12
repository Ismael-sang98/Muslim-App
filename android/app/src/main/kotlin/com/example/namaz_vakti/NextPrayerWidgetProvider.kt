package com.example.namaz_vakti

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * 2×2 widget (ADR 0007): live countdown to the next prayer, "name · time",
 * a six-dot timeline of that prayer's day and the city. Values are written
 * from Flutter via home_widget; the next prayer is recomputed natively.
 */
class NextPrayerWidgetProvider : HomeWidgetProvider() {
    private val dotIds = listOf(
        R.id.w_dot_0, R.id.w_dot_1, R.id.w_dot_2,
        R.id.w_dot_3, R.id.w_dot_4, R.id.w_dot_5,
    )
    private val labelIds = listOf(
        R.id.w_lbl_0, R.id.w_lbl_1, R.id.w_lbl_2,
        R.id.w_lbl_3, R.id.w_lbl_4, R.id.w_lbl_5,
    )

    /** Width from which Android 12+ switches to the wide layout. */
    private val wideFromDp = 250f

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val next = WidgetPrayers.nextPrayer(widgetData)
        val name = next?.let { widgetData.getString("p_${it.key}_name", null) } ?: "—"
        val line = if (next == null) name else "$name · ${next.time}"
        val city = widgetData.getString("city", "").orEmpty()
        val label = widgetData.getString("next_label", "Sonraki Namaz").orEmpty()
        val states = WidgetPrayers.nextDayStates(widgetData)

        fun build(layout: Int, labelled: Boolean) =
            RemoteViews(context.packageName, layout).apply {
                setTextViewText(R.id.w_city, city)
                setTextViewText(R.id.w_name, line)
                if (next != null) {
                    setViewVisibility(R.id.w_countdown, View.VISIBLE)
                    WidgetViews.startCountdown(this, R.id.w_countdown, next.scheduledAtMillis)
                } else {
                    setViewVisibility(R.id.w_countdown, View.GONE)
                }
                WidgetPrayers.keys.forEachIndexed { index, key ->
                    val state = states[key] ?: WidgetPrayers.PrayerState.UPCOMING
                    setImageViewResource(dotIds[index], WidgetViews.dotFor(state))
                    if (labelled) {
                        setTextViewText(labelIds[index], widgetData.getString("p_${key}_name", key))
                        WidgetViews.setTextColorRes(
                            this,
                            context,
                            labelIds[index],
                            when (state) {
                                WidgetPrayers.PrayerState.NEXT -> R.color.widget_next
                                WidgetPrayers.PrayerState.PASSED -> R.color.widget_text_passed
                                WidgetPrayers.PrayerState.UPCOMING -> R.color.widget_text_secondary
                            },
                        )
                    }
                }
                // The visible label became the screen-reader summary.
                setContentDescription(
                    R.id.w_root,
                    listOf(label, line, city).filter { it.isNotBlank() }.joinToString(", "),
                )
                setOnClickPendingIntent(
                    R.id.w_root,
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
                )
            }

        appWidgetIds.forEach { widgetId ->
            val views = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                RemoteViews(
                    mapOf(
                        SizeF(110f, 110f) to build(R.layout.next_prayer_widget, false),
                        SizeF(wideFromDp, 110f) to build(R.layout.next_prayer_widget_wide, true),
                    ),
                )
            } else {
                build(R.layout.next_prayer_widget, false)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }

        PrayerWidgetUpdateScheduler.schedule(context, widgetData)
    }
}
