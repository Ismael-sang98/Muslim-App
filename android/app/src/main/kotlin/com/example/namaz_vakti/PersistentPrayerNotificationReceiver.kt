package com.example.namaz_vakti

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Restores or advances the persistent notification without starting Flutter. */
class PersistentPrayerNotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            actionRefresh,
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON" ->
                PersistentPrayerNotificationManager.restore(context)
        }
    }

    companion object {
        const val actionRefresh = "com.ismaeldev.muslim.REFRESH_PERSISTENT_PRAYER"
    }
}
