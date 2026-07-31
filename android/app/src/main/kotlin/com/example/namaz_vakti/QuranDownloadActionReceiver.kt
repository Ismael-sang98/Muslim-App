package com.example.namaz_vakti

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class QuranDownloadActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            QuranDownloadManager.actionPause -> QuranDownloadManager.pause(context)
            QuranDownloadManager.actionResume -> QuranDownloadManager.resume(context)
            QuranDownloadManager.actionCancel -> QuranDownloadManager.cancel(context)
        }
    }
}
