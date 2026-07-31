package com.example.namaz_vakti

import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import es.antonborri.home_widget.HomeWidgetPlugin

/** Refreshes both widgets natively without starting the Flutter engine. */
class PrayerWidgetUpdateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            actionUpdate,
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED -> updateAll(context)
        }
    }

    private fun updateAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        val data = HomeWidgetPlugin.getData(context)

        val nextPrayerIds = manager.getAppWidgetIds(
            ComponentName(context, NextPrayerWidgetProvider::class.java),
        )
        if (nextPrayerIds.isNotEmpty()) {
            NextPrayerWidgetProvider().onUpdate(context, manager, nextPrayerIds, data)
        }

        val prayerTimesIds = manager.getAppWidgetIds(
            ComponentName(context, PrayerTimesWidgetProvider::class.java),
        )
        if (prayerTimesIds.isNotEmpty()) {
            PrayerTimesWidgetProvider().onUpdate(context, manager, prayerTimesIds, data)
        }

        PrayerWidgetUpdateScheduler.schedule(context, data)
    }

    companion object {
        const val actionUpdate = "com.ismaeldev.muslim.UPDATE_PRAYER_WIDGETS"
    }
}
