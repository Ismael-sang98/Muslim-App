package com.example.namaz_vakti

import android.app.Notification
import android.os.Build
import androidx.annotation.RequiresApi

/**
 * Day timeline of the persistent notification (ADR 0007, Android 16+).
 *
 * One segment per interval between two prayers of the next prayer's day:
 * the gaps between segments mark the prayers. Progress stops on the last
 * passed prayer, which stays true until the next update (made at each
 * prayer). One orange point marks the next prayer: Android draws at most
 * four points and drops those at both ends.
 */
object PrayerDayTimeline {
    private const val brandGreen = 0xFF2EA85D.toInt()
    private const val nextOrange = 0xFFFF9000.toInt()

    /** Minute offsets of the day's prayers from the first one, or null. */
    fun offsets(dayMillis: List<Long>): List<Int>? {
        if (dayMillis.size < 2) return null
        val sorted = dayMillis.sorted()
        val first = sorted.first()
        val offsets = sorted.map { ((it - first) / 60_000L).toInt() }
        return if (offsets.zipWithNext().all { (a, b) -> b > a }) offsets else null
    }

    @RequiresApi(Build.VERSION_CODES.BAKLAVA)
    fun style(dayMillis: List<Long>, nextMillis: Long): Notification.ProgressStyle? {
        val offsets = offsets(dayMillis) ?: return null
        val sorted = dayMillis.sorted()
        val nextIndex = sorted.indexOf(nextMillis)
        if (nextIndex < 0) return null
        val segments = offsets.zipWithNext().map { (a, b) ->
            Notification.ProgressStyle.Segment(b - a).setColor(brandGreen)
        }
        return Notification.ProgressStyle()
            .setStyledByProgress(true)
            .setProgressSegments(segments)
            .setProgressPoints(
                listOf(
                    Notification.ProgressStyle.Point(offsets[nextIndex]).setColor(nextOrange),
                ),
            )
            .setProgress(if (nextIndex == 0) 0 else offsets[nextIndex - 1])
    }
}
