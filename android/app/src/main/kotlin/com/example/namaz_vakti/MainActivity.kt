package com.example.namaz_vakti

import android.content.Intent
import android.net.Uri
import android.os.PowerManager
import android.provider.Settings
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private val batteryChannel = "namaz_vakti/battery"
    private val persistentNotificationChannel = "namaz_vakti/persistent_notification"
    private val quranDownloadsChannel = "namaz_vakti/quran_downloads"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, batteryChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestIgnoreBatteryOptimizations" -> {
                        val pm = getSystemService(POWER_SERVICE) as PowerManager
                        if (!pm.isIgnoringBatteryOptimizations(packageName)) {
                            val intent = Intent(
                                Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                                Uri.parse("package:$packageName")
                            )
                            startActivity(intent)
                        }
                        result.success(null)
                    }
                    "isIgnoringBatteryOptimizations" -> {
                        val pm = getSystemService(POWER_SERVICE) as PowerManager
                        result.success(pm.isIgnoringBatteryOptimizations(packageName))
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            persistentNotificationChannel,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "sync" -> {
                    val arguments = call.arguments as? Map<*, *>
                    if (arguments == null) {
                        result.error("invalid_arguments", "Missing notification data", null)
                    } else {
                        PersistentPrayerNotificationManager.sync(this, arguments)
                        result.success(null)
                    }
                }
                "clear" -> {
                    PersistentPrayerNotificationManager.clear(this)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            quranDownloadsChannel,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    val arguments = call.arguments as? Map<*, *>
                    if (arguments == null) {
                        result.error("invalid_arguments", "Missing download data", null)
                    } else {
                        result.success(QuranDownloadManager.start(this, arguments))
                    }
                }
                "pause" -> {
                    QuranDownloadManager.pause(this)
                    result.success(null)
                }
                "resume" -> {
                    QuranDownloadManager.resume(this)
                    result.success(null)
                }
                "cancel" -> {
                    QuranDownloadManager.cancel(this)
                    result.success(null)
                }
                "getState" -> result.success(QuranDownloadManager.state(this))
                else -> result.notImplemented()
            }
        }
    }
}
