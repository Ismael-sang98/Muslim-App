package com.example.namaz_vakti

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.work.Constraints
import androidx.work.ExistingWorkPolicy
import androidx.work.ForegroundInfo
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.workDataOf
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.UUID

/** Native owner of the persistent complete-surah download queue. */
object QuranDownloadManager {
    const val uniqueWorkName = "quran_complete_surah_downloads"
    const val actionPause = "com.ismaeldev.muslim.QURAN_DOWNLOAD_PAUSE"
    const val actionResume = "com.ismaeldev.muslim.QURAN_DOWNLOAD_RESUME"
    const val actionCancel = "com.ismaeldev.muslim.QURAN_DOWNLOAD_CANCEL"

    private const val preferencesName = "quran_background_downloads"
    private const val queueKey = "queue"
    private const val labelsKey = "labels"
    private const val statusKey = "status"
    private const val totalKey = "total"
    private const val completedKey = "completed"
    private const val progressKey = "progress"
    private const val currentChapterKey = "current_chapter"
    private const val currentNameKey = "current_name"
    private const val currentPartPathKey = "current_part_path"
    private const val wifiOnlyKey = "wifi_only"
    private const val sessionKey = "session_id"
    const val workerSessionInputKey = "session_id"

    private const val channelId = "quran_downloads"
    private const val activeNotificationId = 880021
    private const val statusNotificationId = 880022
    private const val storageReserveBytes = 50L * 1024L * 1024L

    fun start(context: Context, arguments: Map<*, *>): Map<String, Any> {
        val entries = arguments["entries"] as? List<*> ?: emptyList<Any>()
        val queue = JSONArray()
        var requiredBytes = 0L
        for (rawEntry in entries) {
            val entry = rawEntry as? Map<*, *> ?: continue
            val url = entry["url"] as? String ?: continue
            val chapterId = (entry["chapter_id"] as? Number)?.toInt() ?: continue
            val reciterId = (entry["reciter_id"] as? Number)?.toInt() ?: continue
            val fileSize = (entry["file_size"] as? Number)?.toLong() ?: 0L
            requiredBytes += fileSize.coerceAtLeast(0L)
            queue.put(
                JSONObject()
                    .put("reciter_id", reciterId)
                    .put("chapter_id", chapterId)
                    .put("name", entry["name"] as? String ?: "Quran $chapterId")
                    .put("arabic_name", entry["arabic_name"] as? String ?: "")
                    .put("url", url)
                    .put("file_size", fileSize)
                    .put("format", entry["format"] as? String ?: "mp3")
            )
        }
        if (queue.length() == 0) return mapOf("status" to "empty")

        // STO-04: a new session replaces the old one, so any `.part` left by a
        // killed or cancelled worker is an orphan.
        sweepPartialFiles(context)
        val availableBytes = context.filesDir.usableSpace
        if (requiredBytes + storageReserveBytes > availableBytes) {
            return mapOf(
                "status" to "insufficient_storage",
                "required_bytes" to requiredBytes,
                "available_bytes" to availableBytes,
            )
        }

        val labels = JSONObject()
        val rawLabels = arguments["labels"] as? Map<*, *> ?: emptyMap<Any, Any>()
        for ((key, value) in rawLabels) {
            if (key is String && value is String) labels.put(key, value)
        }
        val wifiOnly = arguments["wifi_only"] as? Boolean ?: true
        val initialStatus = if (wifiOnly && !hasUnmeteredConnection(context)) {
            "waiting_wifi"
        } else {
            "queued"
        }

        preferences(context).edit()
            .putString(queueKey, queue.toString())
            .putString(labelsKey, labels.toString())
            .putString(statusKey, initialStatus)
            .putInt(totalKey, queue.length())
            .putInt(completedKey, 0)
            .putFloat(progressKey, 0f)
            .putInt(currentChapterKey, 0)
            .putString(currentNameKey, "")
            .putString(currentPartPathKey, "")
            .putBoolean(wifiOnlyKey, wifiOnly)
            .putString(sessionKey, UUID.randomUUID().toString())
            .apply()

        enqueue(context, replace = true)
        showWaiting(context)
        return mapOf(
            "status" to initialStatus,
            "required_bytes" to requiredBytes,
            "available_bytes" to availableBytes,
        )
    }

    /** Serialises user actions (pause/cancel) with the worker's progress writes. */
    private val stateLock = Any()

    private fun sweepPartialFiles(context: Context) {
        File(context.filesDir, "quran_audio")
            .walkTopDown()
            .maxDepth(2)
            .filter { it.isFile && it.name.endsWith(".mp3.part") }
            .forEach { it.delete() }
    }

    fun pause(context: Context) {
        val prefs = preferences(context)
        if (readQueue(context).length() == 0) return
        synchronized(stateLock) { prefs.edit().putString(statusKey, "paused").commit() }
        WorkManager.getInstance(context).cancelUniqueWork(uniqueWorkName)
        showPaused(context, error = false)
    }

    fun resume(context: Context) {
        if (readQueue(context).length() == 0) return
        val prefs = preferences(context)
        val wifiOnly = prefs.getBoolean(wifiOnlyKey, true)
        prefs.edit()
            .putString(
                statusKey,
                if (wifiOnly && !hasUnmeteredConnection(context)) "waiting_wifi" else "queued",
            )
            .apply()
        notificationManager(context).cancel(statusNotificationId)
        enqueue(context, replace = true)
        showWaiting(context)
    }

    fun cancel(context: Context) {
        val prefs = preferences(context)
        val partPath = prefs.getString(currentPartPathKey, "").orEmpty()
        if (partPath.isNotEmpty()) File(partPath).delete()
        synchronized(stateLock) { prefs.edit()
            .putString(queueKey, "[]")
            .putString(statusKey, "idle")
            .putInt(totalKey, 0)
            .putInt(completedKey, 0)
            .putFloat(progressKey, 0f)
            .putInt(currentChapterKey, 0)
            .putString(currentNameKey, "")
            .putString(currentPartPathKey, "")
            .putString(sessionKey, UUID.randomUUID().toString())
            .commit() }
        WorkManager.getInstance(context).cancelUniqueWork(uniqueWorkName)
        notificationManager(context).cancel(activeNotificationId)
        notificationManager(context).cancel(statusNotificationId)
    }

    fun state(context: Context): Map<String, Any> {
        val prefs = preferences(context)
        val queue = readQueue(context)
        val entries = buildList<Map<String, Any?>> {
            for (index in 0 until queue.length()) {
                val item = queue.optJSONObject(index) ?: continue
                add(
                    mapOf(
                        "reciter_id" to item.optInt("reciter_id"),
                        "chapter_id" to item.optInt("chapter_id"),
                        "name" to item.optString("name"),
                        "arabic_name" to item.optString("arabic_name"),
                        "url" to item.optString("url"),
                        "file_size" to item.optLong("file_size"),
                        "format" to item.optString("format", "mp3"),
                    )
                )
            }
        }
        return mapOf(
            "status" to prefs.getString(statusKey, "idle").orEmpty(),
            "queue" to entries,
            "total" to prefs.getInt(totalKey, 0),
            "completed" to prefs.getInt(completedKey, 0),
            "progress" to prefs.getFloat(progressKey, 0f).toDouble(),
            "current_chapter" to prefs.getInt(currentChapterKey, 0),
            "current_name" to prefs.getString(currentNameKey, "").orEmpty(),
            "wifi_only" to prefs.getBoolean(wifiOnlyKey, true),
        )
    }

    fun enqueue(context: Context, replace: Boolean) {
        val wifiOnly = preferences(context).getBoolean(wifiOnlyKey, true)
        val constraints = Constraints.Builder()
            .setRequiredNetworkType(if (wifiOnly) NetworkType.UNMETERED else NetworkType.CONNECTED)
            .setRequiresStorageNotLow(true)
            .build()
        val request = OneTimeWorkRequestBuilder<QuranDownloadWorker>()
            .setInputData(
                workDataOf(
                    workerSessionInputKey to preferences(context)
                        .getString(sessionKey, "")
                        .orEmpty(),
                )
            )
            .setConstraints(constraints)
            .addTag(uniqueWorkName)
            .build()
        WorkManager.getInstance(context).enqueueUniqueWork(
            uniqueWorkName,
            if (replace) ExistingWorkPolicy.REPLACE else ExistingWorkPolicy.KEEP,
            request,
        )
    }

    fun readQueue(context: Context): JSONArray {
        val raw = preferences(context).getString(queueKey, "[]").orEmpty()
        return try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
    }

    fun isCurrentSession(context: Context, sessionId: String): Boolean {
        return sessionId.isNotEmpty() &&
            preferences(context).getString(sessionKey, "") == sessionId
    }

    fun labels(context: Context): JSONObject {
        val raw = preferences(context).getString(labelsKey, "{}").orEmpty()
        return try {
            JSONObject(raw)
        } catch (_: Exception) {
            JSONObject()
        }
    }

    fun updateRunningState(
        context: Context,
        chapterId: Int,
        name: String,
        partPath: String,
        progress: Double,
    ) = synchronized(stateLock) {
        val prefs = preferences(context)
        // A pause or cancel that just landed wins over an in-flight progress tick.
        val status = prefs.getString(statusKey, "idle")
        if (status == "paused" || status == "idle" || readQueue(context).length() == 0) {
            return@synchronized
        }
        prefs.edit()
            .putString(statusKey, "running")
            .putInt(currentChapterKey, chapterId)
            .putString(currentNameKey, name)
            .putString(currentPartPathKey, partPath)
            .putFloat(progressKey, progress.toFloat())
            .apply()
    }

    fun markItemComplete(context: Context, remaining: JSONArray) {
        val prefs = preferences(context)
        prefs.edit()
            .putString(queueKey, remaining.toString())
            .putInt(completedKey, prefs.getInt(completedKey, 0) + 1)
            .putFloat(progressKey, 0f)
            .putInt(currentChapterKey, 0)
            .putString(currentNameKey, "")
            .putString(currentPartPathKey, "")
            .apply()
    }

    fun markWaitingAfterStop(context: Context) {
        val prefs = preferences(context)
        if (readQueue(context).length() == 0) return
        val status = prefs.getString(statusKey, "idle")
        if (status == "running") {
            prefs.edit().putString(statusKey, "waiting_wifi").apply()
            showWaiting(context)
        }
    }

    /** « Wi-Fi only » and no unmetered network left: a failed file is a lost Wi-Fi, not an error. */
    fun lostUnmeteredNetwork(context: Context): Boolean =
        preferences(context).getBoolean(wifiOnlyKey, true) && !hasUnmeteredConnection(context)

    fun markError(context: Context) {
        if (readQueue(context).length() == 0) return
        val currentStatus = preferences(context).getString(statusKey, "idle")
        if (currentStatus == "idle" || currentStatus == "paused") return
        preferences(context).edit().putString(statusKey, "error").apply()
        showPaused(context, error = true)
    }

    fun markComplete(context: Context) {
        val prefs = preferences(context)
        prefs.edit()
            .putString(statusKey, "complete")
            .putFloat(progressKey, 1f)
            .putInt(currentChapterKey, 0)
            .putString(currentNameKey, "")
            .putString(currentPartPathKey, "")
            .apply()
        notificationManager(context).cancel(activeNotificationId)
        showComplete(context)
    }

    fun foregroundInfo(context: Context, name: String, progress: Int): ForegroundInfo {
        createChannel(context)
        notificationManager(context).cancel(statusNotificationId)
        val labels = labels(context)
        val total = preferences(context).getInt(totalKey, 0)
        val completed = preferences(context).getInt(completedKey, 0)
        val notification = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_notification_mosque)
            .setContentTitle(labels.optString("title", "Quran downloads"))
            .setContentText("$name · $completed/$total")
            .setContentIntent(contentIntent(context))
            .setOnlyAlertOnce(true)
            .setOngoing(true)
            .setColor(Color.rgb(46, 168, 93))
            .setProgress(100, progress.coerceIn(0, 100), false)
            .addAction(
                android.R.drawable.ic_media_pause,
                labels.optString("pause", "Pause"),
                actionIntent(context, actionPause, 880031),
            )
            .addAction(
                android.R.drawable.ic_delete,
                labels.optString("cancel", "Cancel"),
                actionIntent(context, actionCancel, 880032),
            )
            .build()
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ForegroundInfo(
                activeNotificationId,
                notification,
                android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
            )
        } else {
            ForegroundInfo(activeNotificationId, notification)
        }
    }

    fun showWaiting(context: Context) {
        if (readQueue(context).length() == 0) return
        val labels = labels(context)
        showStatusNotification(
            context,
            labels.optString("title", "Quran downloads"),
            labels.optString("waiting", "Waiting for network"),
            includeResume = false,
        )
    }

    private fun showPaused(context: Context, error: Boolean) {
        val labels = labels(context)
        showStatusNotification(
            context,
            labels.optString("title", "Quran downloads"),
            labels.optString(if (error) "error" else "paused", "Download paused"),
            includeResume = true,
        )
    }

    private fun showComplete(context: Context) {
        createChannel(context)
        val labels = labels(context)
        val notification = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_notification_mosque)
            .setContentTitle(labels.optString("title", "Quran downloads"))
            .setContentText(labels.optString("complete", "Downloads completed"))
            .setContentIntent(contentIntent(context))
            .setAutoCancel(true)
            .setColor(Color.rgb(46, 168, 93))
            .build()
        notificationManager(context).notify(statusNotificationId, notification)
    }

    private fun showStatusNotification(
        context: Context,
        title: String,
        text: String,
        includeResume: Boolean,
    ) {
        createChannel(context)
        val labels = labels(context)
        val builder = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_notification_mosque)
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(contentIntent(context))
            .setOnlyAlertOnce(true)
            .setOngoing(true)
            .setColor(Color.rgb(46, 168, 93))
        if (includeResume) {
            builder.addAction(
                android.R.drawable.ic_media_play,
                labels.optString("resume", "Resume"),
                actionIntent(context, actionResume, 880033),
            )
        }
        builder.addAction(
            android.R.drawable.ic_delete,
            labels.optString("cancel", "Cancel"),
            actionIntent(context, actionCancel, 880034),
        )
        notificationManager(context).notify(statusNotificationId, builder.build())
    }

    private fun createChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val labels = labels(context)
        val channel = NotificationChannel(
            channelId,
            labels.optString("channel", "Quran downloads"),
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = labels.optString("channel_description", "Offline Quran audio downloads")
            setSound(null, null)
            enableVibration(false)
            setShowBadge(false)
        }
        notificationManager(context).createNotificationChannel(channel)
    }

    private fun actionIntent(
        context: Context,
        action: String,
        requestCode: Int,
    ): PendingIntent {
        val intent = Intent(context, QuranDownloadActionReceiver::class.java).apply {
            this.action = action
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun contentIntent(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        return PendingIntent.getActivity(
            context,
            880035,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun hasUnmeteredConnection(context: Context): Boolean {
        val manager = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val network = manager.activeNetwork ?: return false
        val capabilities = manager.getNetworkCapabilities(network) ?: return false
        return capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)
    }

    private fun preferences(context: Context) =
        context.getSharedPreferences(preferencesName, Context.MODE_PRIVATE)

    private fun notificationManager(context: Context) =
        context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
}
