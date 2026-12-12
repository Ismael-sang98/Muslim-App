import 'package:meta/meta.dart';

import '../../features/prayer_times/domain/daily_prayer_times.dart';
import '../../features/prayer_times/domain/prayer_key.dart';
import '../../l10n/app_localizations.dart';
import '../utils/localized_names.dart';

/// Reminder `N` minutes before a prayer, or the alert at the prayer time.
enum NotificationKind {
  reminder(0),
  atTime(1);

  const NotificationKind(this.digit);

  /// Last digit of the notification id (docs/01 §5.1).
  final int digit;
}

/// Id reserved for the persistent notification (docs/01 §5.1).
const int persistentNotificationId = 999999;

/// Planning window (TX-04): 30 days × 6 prayers × 2 kinds ≤ 360 alarms,
/// under Android's ~500 alarm ceiling.
const Duration notificationWindow = Duration(days: 30);

/// docs/01 §5.1: `(year mod 100) × 100000 + month × 10000 + day × 100 +
/// prayerIndex × 10 + kind`.
int notificationId(DateTime day, PrayerKey prayer, NotificationKind kind) =>
    (day.year % 100) * 100000 +
    day.month * 10000 +
    day.day * 100 +
    prayer.index * 10 +
    kind.digit;

/// One alarm to hand to the system. [at] is an Istanbul wall-clock time.
@immutable
class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.kind,
    required this.prayer,
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;
  final NotificationKind kind;
  final PrayerKey prayer;

  @override
  bool operator ==(Object other) =>
      other is PlannedNotification &&
      other.id == id &&
      other.at == at &&
      other.title == title &&
      other.body == body &&
      other.kind == kind &&
      other.prayer == prayer;

  @override
  int get hashCode => Object.hash(id, at, title, body, kind, prayer);
}

/// Union of the cached months `≥` the current one, deduplicated by date
/// (the last occurrence wins) and sorted (TX-04, DEF-02).
List<DailyPrayerTimes> mergeScheduleDays(
  Iterable<Iterable<DailyPrayerTimes>> months,
) {
  final byDate = <String, DailyPrayerTimes>{};
  for (final month in months) {
    for (final day in month) {
      byDate[day.date] = day;
    }
  }
  final keys = byDate.keys.toList()..sort();
  return [for (final key in keys) byDate[key]!];
}

/// The alarms for the next 30 days (docs/01 M2 rules 2–5, TX-04): for each
/// enabled prayer, a reminder [reminderMinutes] before and an alert at the
/// time, both only when still in the future. Sorted by time.
List<PlannedNotification> buildNotificationPlan({
  required List<DailyPrayerTimes> days,
  required Map<String, bool> enabled,
  required int reminderMinutes,
  required DateTime now,
  required AppLocalizations l10n,
}) {
  final end = now.add(notificationWindow);
  final plan = <PlannedNotification>[];
  for (final day in days) {
    final date = day.day;
    if (date == null || !day.hasValidTimes) continue;
    for (final prayer in PrayerKey.values) {
      if (enabled[prayer.id] != true) continue;
      final at = day.dateTimeOf(prayer);
      if (at == null || !at.isBefore(end)) continue;
      final name = prayerName(l10n, prayer.id);
      final reminderAt = at.subtract(Duration(minutes: reminderMinutes));
      if (reminderAt.isAfter(now)) {
        plan.add(
          PlannedNotification(
            id: notificationId(date, prayer, NotificationKind.reminder),
            at: reminderAt,
            title: l10n.notifReminderTitle(name),
            body: l10n.notifReminderBody(name, reminderMinutes),
            kind: NotificationKind.reminder,
            prayer: prayer,
          ),
        );
      }
      if (at.isAfter(now)) {
        plan.add(
          PlannedNotification(
            id: notificationId(date, prayer, NotificationKind.atTime),
            at: at,
            title: l10n.notifAtTimeTitle(name),
            body: l10n.notifAtTimeBody(name),
            kind: NotificationKind.atTime,
            prayer: prayer,
          ),
        );
      }
    }
  }
  plan.sort((a, b) => a.at.compareTo(b.at));
  return plan;
}

/// One step of the persistent notification: title and when it starts
/// counting down (docs/01 M2 rule 6).
typedef PersistentEntry = ({String title, DateTime at});

/// Today's prayers, passed ones included (the native day timeline, ADR
/// 0007), then every upcoming prayer in the window, whatever the per-prayer
/// toggles: the persistent notification is always on (docs/01 M2 rule 6).
List<PersistentEntry> buildPersistentEntries({
  required List<DailyPrayerTimes> days,
  required DateTime now,
  required AppLocalizations l10n,
}) {
  final end = now.add(notificationWindow);
  final startOfToday = DateTime(now.year, now.month, now.day);
  final entries = <PersistentEntry>[];
  for (final day in days) {
    if (!day.hasValidTimes) continue;
    for (final prayer in PrayerKey.values) {
      final at = day.dateTimeOf(prayer);
      if (at == null || at.isBefore(startOfToday) || !at.isBefore(end)) {
        continue;
      }
      entries.add((
        title: l10n.persistentEntryTitle(
          prayerName(l10n, prayer.id),
          day.timeOf(prayer),
        ),
        at: at,
      ));
    }
  }
  entries.sort((a, b) => a.at.compareTo(b.at));
  return entries;
}

/// "{remaining} • {city}" body of the Flutter fallback (docs/01 M2 rule 7,
/// §5.6: minutes rounded up, capped at 24 h).
String persistentFallbackBody({
  required DateTime next,
  required DateTime now,
  required String city,
  required AppLocalizations l10n,
}) {
  final seconds = next.difference(now).inSeconds;
  final totalMinutes = ((seconds + 59) ~/ 60).clamp(0, 1440);
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  final duration = hours > 0
      ? l10n.persistentDurationHoursMinutes(hours, minutes)
      : l10n.persistentDurationMinutes(minutes);
  final remaining = l10n.persistentTimeRemaining(duration);
  final trimmed = city.trim();
  return trimmed.isEmpty
      ? remaining
      : l10n.persistentBodyWithCity(remaining, trimmed);
}
