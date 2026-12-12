package com.example.namaz_vakti

import android.content.SharedPreferences
import org.json.JSONArray
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.GregorianCalendar
import java.util.Locale
import java.util.TimeZone

/** Prayer schedule calculations shared by both Android home-screen widgets. */
object WidgetPrayers {
    val keys = listOf("imsak", "gunes", "ogle", "ikindi", "aksam", "yatsi")
    private val istanbulTimeZone = TimeZone.getTimeZone("Europe/Istanbul")

    data class DaySchedule(
        val date: String,
        val times: Map<String, String>,
    )

    data class NextPrayer(
        val key: String,
        val time: String,
        val date: String,
        val scheduledAtMillis: Long,
    )

    /** Place of one prayer in its day's timeline (ADR 0007). */
    enum class PrayerState { PASSED, NEXT, UPCOMING }

    /**
     * States of the six prayers of [dayKey] given the [next] prayer: before
     * the next one they are passed, after it upcoming. A day entirely before
     * the next prayer's day is passed; without any next prayer nothing is
     * known, so every prayer stays upcoming.
     */
    fun statesFor(next: NextPrayer?, dayKey: String): Map<String, PrayerState> {
        val nextIndex = next?.let { keys.indexOf(it.key) } ?: -1
        return keys.withIndex().associate { (index, key) ->
            key to when {
                next == null -> PrayerState.UPCOMING
                next.date > dayKey -> PrayerState.PASSED
                next.date < dayKey -> PrayerState.UPCOMING
                index < nextIndex -> PrayerState.PASSED
                index == nextIndex -> PrayerState.NEXT
                else -> PrayerState.UPCOMING
            }
        }
    }

    /** Timeline of the next prayer's day (2×2 widget). */
    fun nextDayStates(
        data: SharedPreferences,
        nowMillis: Long = System.currentTimeMillis(),
    ): Map<String, PrayerState> {
        val next = nextPrayer(data, nowMillis)
        return statesFor(next, next?.date ?: dateKey(nowMillis))
    }

    /** Timeline of today (6-prayer widget). */
    fun todayStates(
        data: SharedPreferences,
        nowMillis: Long = System.currentTimeMillis(),
    ): Map<String, PrayerState> = statesFor(nextPrayer(data, nowMillis), dateKey(nowMillis))

    fun nextPrayer(data: SharedPreferences, nowMillis: Long = System.currentTimeMillis()): NextPrayer? {
        val schedule = readSchedule(data)
        for (day in schedule.sortedBy { it.date }) {
            for (key in keys) {
                val time = day.times[key] ?: continue
                val scheduledAt = scheduledAtMillis(day.date, time) ?: continue
                if (scheduledAt > nowMillis) {
                    return NextPrayer(key, time, day.date, scheduledAt)
                }
            }
        }

        if (schedule.isNotEmpty()) return null

        // Compatibility with widget data saved by older app versions.
        val today = dateKey(nowMillis)
        for (key in keys) {
            val time = data.getString("p_${key}_time", null) ?: continue
            val scheduledAt = scheduledAtMillis(today, time) ?: continue
            if (scheduledAt > nowMillis) {
                return NextPrayer(key, time, today, scheduledAt)
            }
        }
        return null
    }

    fun todaySchedule(
        data: SharedPreferences,
        nowMillis: Long = System.currentTimeMillis(),
    ): DaySchedule? {
        val todayKey = dateKey(nowMillis)
        val schedule = readSchedule(data)
        val saved = schedule.firstOrNull { it.date == todayKey }
        if (saved != null) return saved
        if (schedule.isNotEmpty()) return null

        val legacyTimes = keys.mapNotNull { key ->
            data.getString("p_${key}_time", null)?.let { key to it }
        }.toMap()
        return if (legacyTimes.isEmpty()) null else DaySchedule(todayKey, legacyTimes)
    }

    fun formattedTodayDate(
        data: SharedPreferences,
        nowMillis: Long = System.currentTimeMillis(),
    ): String {
        val languageCode = data.getString("language_code", "tr") ?: "tr"
        val locale = when (languageCode) {
            "en", "fr", "tr" -> Locale.forLanguageTag(languageCode)
            else -> Locale.forLanguageTag("tr")
        }
        return SimpleDateFormat("d MMMM yyyy", locale).apply {
            timeZone = istanbulTimeZone
        }.format(Date(nowMillis))
    }

    fun nextMidnightMillis(nowMillis: Long = System.currentTimeMillis()): Long {
        return GregorianCalendar(istanbulTimeZone).apply {
            timeInMillis = nowMillis
            add(Calendar.DAY_OF_MONTH, 1)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 2)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
    }

    private fun readSchedule(data: SharedPreferences): List<DaySchedule> {
        val raw = data.getString("prayer_schedule_json", null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            buildList {
                for (index in 0 until array.length()) {
                    val item = array.optJSONObject(index) ?: continue
                    val date = item.optString("date")
                    if (!date.matches(Regex("^\\d{4}-\\d{2}-\\d{2}$"))) continue
                    val times = keys.mapNotNull { key ->
                        val value = item.optString(key)
                        if (isValidTime(value)) key to value else null
                    }.toMap()
                    if (times.isNotEmpty()) add(DaySchedule(date, times))
                }
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun scheduledAtMillis(date: String, time: String): Long? {
        val dateParts = date.split("-")
        val timeParts = time.split(":")
        if (dateParts.size != 3 || timeParts.size != 2) return null
        val year = dateParts[0].toIntOrNull() ?: return null
        val month = dateParts[1].toIntOrNull() ?: return null
        val day = dateParts[2].toIntOrNull() ?: return null
        val hour = timeParts[0].toIntOrNull() ?: return null
        val minute = timeParts[1].toIntOrNull() ?: return null
        if (month !in 1..12 || day !in 1..31 || hour !in 0..23 || minute !in 0..59) return null

        val calendar = GregorianCalendar(istanbulTimeZone).apply {
            isLenient = false
            clear()
            set(year, month - 1, day, hour, minute, 0)
        }
        return try {
            calendar.timeInMillis
        } catch (_: IllegalArgumentException) {
            null
        }
    }

    fun dateKey(nowMillis: Long): String {
        return SimpleDateFormat("yyyy-MM-dd", Locale.US).apply {
            timeZone = istanbulTimeZone
        }.format(Date(nowMillis))
    }

    private fun isValidTime(time: String): Boolean {
        val parts = time.split(":")
        if (parts.size != 2) return false
        val hour = parts[0].toIntOrNull() ?: return false
        val minute = parts[1].toIntOrNull() ?: return false
        return hour in 0..23 && minute in 0..59
    }
}
