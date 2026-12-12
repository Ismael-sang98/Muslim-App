package com.example.namaz_vakti

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

/**
 * Owns the persistent next-prayer notification on Android.
 *
 * Flutter stores the localized prayer titles and their timestamps here. The
 * system chronometer keeps counting down while the Dart isolate is suspended,
 * and a single alarm advances the notification at the next prayer time.
 */
object PersistentPrayerNotificationManager {
    private const val preferencesName = "persistent_prayer_notification"
    private const val entriesKey = "entries"
    private const val cityKey = "city"
    private const val channelNameKey = "channel_name"
    private const val channelDescriptionKey = "channel_description"

    private const val channelId = "prayer_persistent"
    private const val notificationId = 999999
    private const val alarmRequestCode = 99117
    private const val contentRequestCode = 99118

    data class PrayerEntry(
        val title: String,
        val scheduledAtMillis: Long,
    )

    fun sync(context: Context, arguments: Map<*, *>) {
        val jsonEntries = JSONArray()
        val entries = arguments["entries"] as? List<*> ?: emptyList<Any>()
        for (item in entries) {
            val map = item as? Map<*, *> ?: continue
            val title = map["title"] as? String ?: continue
            val scheduledAtMillis = (map["scheduledAtMillis"] as? Number)?.toLong() ?: continue
            jsonEntries.put(
                JSONObject()
                    .put("title", title)
                    .put("scheduledAtMillis", scheduledAtMillis)
            )
        }

        preferences(context).edit()
            .putString(entriesKey, jsonEntries.toString())
            .putString(cityKey, arguments["city"] as? String ?: "")
            .putString(channelNameKey, arguments["channelName"] as? String ?: "Next Prayer")
            .putString(
                channelDescriptionKey,
                arguments["channelDescription"] as? String ?: "Shows the next prayer time",
            )
            .apply()

        showCurrentAndSchedule(context)
    }

    fun restore(context: Context) {
        showCurrentAndSchedule(context)
    }

    fun clear(context: Context) {
        preferences(context).edit().clear().apply()
        notificationManager(context).cancel(notificationId)
        cancelTransitionAlarm(context)
    }

    private fun showCurrentAndSchedule(context: Context) {
        val now = System.currentTimeMillis()
        val next = readEntries(context)
            .asSequence()
            .filter { it.scheduledAtMillis > now }
            .minByOrNull { it.scheduledAtMillis }

        if (next == null) {
            notificationManager(context).cancel(notificationId)
            cancelTransitionAlarm(context)
            return
        }

        createChannel(context)
        scheduleTransitionAlarm(context, next.scheduledAtMillis + 2_000L)

        val manager = notificationManager(context)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
            !manager.areNotificationsEnabled()
        ) return

        val prefs = preferences(context)
        val city = prefs.getString(cityKey, "").orEmpty()
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, channelId)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }

        builder
            .setSmallIcon(R.drawable.ic_notification_mosque)
            .setContentTitle(next.title)
            .setContentText(city)
            .setContentIntent(contentIntent(context))
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(true)
            .setCategory(Notification.CATEGORY_EVENT)
            .setColor(Color.rgb(46, 168, 93))
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setWhen(next.scheduledAtMillis)
            .setShowWhen(true)
            .setUsesChronometer(true)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            builder.setChronometerCountDown(true)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.BAKLAVA) {
            val day = WidgetPrayers.dateKey(next.scheduledAtMillis)
            val dayMillis = readEntries(context)
                .map { it.scheduledAtMillis }
                .filter { WidgetPrayers.dateKey(it) == day }
            PrayerDayTimeline.style(dayMillis, next.scheduledAtMillis)?.let(builder::setStyle)
        }

        manager.notify(notificationId, builder.build())
    }

    private fun createChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val prefs = preferences(context)
        val channel = NotificationChannel(
            channelId,
            prefs.getString(channelNameKey, "Next Prayer"),
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = prefs.getString(channelDescriptionKey, "Shows the next prayer time")
            setSound(null, null)
            enableVibration(false)
            enableLights(false)
            setShowBadge(false)
        }
        notificationManager(context).createNotificationChannel(channel)
    }

    private fun readEntries(context: Context): List<PrayerEntry> {
        val raw = preferences(context).getString(entriesKey, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            buildList {
                for (index in 0 until array.length()) {
                    val item = array.optJSONObject(index) ?: continue
                    val title = item.optString("title")
                    val scheduledAtMillis = item.optLong("scheduledAtMillis")
                    if (title.isNotBlank() && scheduledAtMillis > 0) {
                        add(PrayerEntry(title, scheduledAtMillis))
                    }
                }
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun scheduleTransitionAlarm(context: Context, triggerAtMillis: Long) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pendingIntent = transitionPendingIntent(context)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                !alarmManager.canScheduleExactAlarms()
            ) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent,
                )
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent,
                )
            } else {
                alarmManager.setExact(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent,
                )
            }
        } catch (_: SecurityException) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent,
                )
            } else {
                alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
            }
        }
    }

    private fun cancelTransitionAlarm(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarmManager.cancel(transitionPendingIntent(context))
    }

    private fun transitionPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, PersistentPrayerNotificationReceiver::class.java).apply {
            action = PersistentPrayerNotificationReceiver.actionRefresh
        }
        return PendingIntent.getBroadcast(
            context,
            alarmRequestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or immutablePendingIntentFlag(),
        )
    }

    private fun contentIntent(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        return PendingIntent.getActivity(
            context,
            contentRequestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or immutablePendingIntentFlag(),
        )
    }

    private fun immutablePendingIntentFlag() =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_IMMUTABLE
        } else {
            0
        }

    private fun preferences(context: Context) =
        context.getSharedPreferences(preferencesName, Context.MODE_PRIVATE)

    private fun notificationManager(context: Context) =
        context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
}
