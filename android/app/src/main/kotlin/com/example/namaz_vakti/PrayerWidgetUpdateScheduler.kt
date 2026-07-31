package com.example.namaz_vakti

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build

/** Schedules one native widget refresh at the next prayer transition or midnight. */
object PrayerWidgetUpdateScheduler {
    private const val requestCode = 99119

    fun schedule(context: Context, data: SharedPreferences) {
        if (!hasInstalledWidget(context)) {
            cancel(context)
            return
        }

        val nextPrayer = WidgetPrayers.nextPrayer(data)?.scheduledAtMillis?.plus(2_000L)
        val nextMidnight = WidgetPrayers.nextMidnightMillis()
        val triggerAt = listOfNotNull(nextPrayer, nextMidnight).minOrNull() ?: return
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pendingIntent = pendingIntent(context)

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                !alarmManager.canScheduleExactAlarms()
            ) {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAt,
                    pendingIntent,
                )
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
            }
        } catch (_: SecurityException) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
            } else {
                alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
            }
        }
    }

    fun cancel(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarmManager.cancel(pendingIntent(context))
    }

    private fun hasInstalledWidget(context: Context): Boolean {
        val manager = AppWidgetManager.getInstance(context)
        return manager.getAppWidgetIds(
            ComponentName(context, NextPrayerWidgetProvider::class.java),
        ).isNotEmpty() || manager.getAppWidgetIds(
            ComponentName(context, PrayerTimesWidgetProvider::class.java),
        ).isNotEmpty()
    }

    private fun pendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, PrayerWidgetUpdateReceiver::class.java).apply {
            action = PrayerWidgetUpdateReceiver.actionUpdate
        }
        val immutableFlag = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_IMMUTABLE
        } else {
            0
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or immutableFlag,
        )
    }
}
