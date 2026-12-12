package com.example.namaz_vakti

import com.example.namaz_vakti.WidgetPrayers.PrayerState.NEXT
import com.example.namaz_vakti.WidgetPrayers.PrayerState.PASSED
import com.example.namaz_vakti.WidgetPrayers.PrayerState.UPCOMING
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** Widget and notification timelines (ADR 0007). */
class PrayerTimelineTest {
    private fun next(key: String, date: String = "2026-12-13") =
        WidgetPrayers.NextPrayer(key, "13:04", date, 0L)

    private fun states(vararg values: WidgetPrayers.PrayerState) =
        WidgetPrayers.keys.zip(values.toList()).toMap()

    @Test
    fun `prayers before the next one are passed, after it upcoming`() {
        assertEquals(
            states(PASSED, PASSED, NEXT, UPCOMING, UPCOMING, UPCOMING),
            WidgetPrayers.statesFor(next("ogle"), "2026-12-13"),
        )
    }

    @Test
    fun `after yatsi today is fully passed and tomorrow starts with imsak`() {
        val tomorrow = next("imsak", "2026-12-14")
        assertEquals(
            states(PASSED, PASSED, PASSED, PASSED, PASSED, PASSED),
            WidgetPrayers.statesFor(tomorrow, "2026-12-13"),
        )
        assertEquals(
            states(NEXT, UPCOMING, UPCOMING, UPCOMING, UPCOMING, UPCOMING),
            WidgetPrayers.statesFor(tomorrow, "2026-12-14"),
        )
    }

    @Test
    fun `without a next prayer nothing is marked passed`() {
        assertEquals(
            states(UPCOMING, UPCOMING, UPCOMING, UPCOMING, UPCOMING, UPCOMING),
            WidgetPrayers.statesFor(null, "2026-12-13"),
        )
    }

    @Test
    fun `timeline offsets are minutes from the first prayer`() {
        val imsak = 1_000_000L
        val day = listOf(imsak + 600 * 60_000L, imsak, imsak + 90 * 60_000L)
        assertEquals(listOf(0, 90, 600), PrayerDayTimeline.offsets(day))
    }

    @Test
    fun `timeline needs two distinct prayers`() {
        assertNull(PrayerDayTimeline.offsets(listOf(5L)))
        assertNull(PrayerDayTimeline.offsets(listOf(60_000L, 60_000L)))
    }
}
