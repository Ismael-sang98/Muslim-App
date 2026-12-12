import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/utils/localized_names.dart';
import '../../../../core/widgets/prayer_row.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/daily_prayer_times.dart';
import '../../domain/prayer_key.dart';

/// The six markers of the day with their exclusive statuses (docs/05 §2
/// `PrayerRow`). The [pinned] row always shows; the others unfold with
/// [reveal] (0 folded → 1 open), each on its own slice of the timeline so
/// they cascade in reading order and fold back in reverse (ADR 0005).
class TodayPrayersList extends StatelessWidget {
  const TodayPrayersList({
    super.key,
    required this.today,
    required this.now,
    required this.current,
    required this.next,
    required this.pinned,
    this.reveal = kAlwaysCompleteAnimation,
  });

  final DailyPrayerTimes today;
  final DateTime now;
  final PrayerKey? current;

  /// Next marker, only when it falls on [today].
  final PrayerKey? next;
  final PrayerKey? pinned;
  final Animation<double> reveal;

  /// Share of the timeline each folded row uses; the rest staggers them.
  static const double _rowSpan = 0.6;

  PrayerRowStatus _statusOf(PrayerKey key) {
    if (key == current) return PrayerRowStatus.current;
    if (key == next) return PrayerRowStatus.next;
    final at = today.dateTimeOf(key);
    if (at != null && at.isBefore(now)) return PrayerRowStatus.passed;
    return PrayerRowStatus.upcoming;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final folded = PrayerKey.values.where((k) => k != pinned).toList();
    final step = folded.length > 1 ? (1 - _rowSpan) / (folded.length - 1) : 0.0;
    // Rows stay their own nodes instead of merging into the card's button
    // label.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final key in PrayerKey.values)
            _row(
              PrayerRow(
                name: prayerName(l10n, key.id),
                time: today.timeOf(key),
                status: _statusOf(key),
              ),
              key == pinned ? null : folded.indexOf(key) * step,
            ),
        ],
      ),
    );
  }

  Widget _row(PrayerRow row, double? start) {
    if (start == null) return row;
    final slice = reveal.drive(
      CurveTween(
        curve: Interval(start, start + _rowSpan, curve: AppMotion.curve),
      ),
    );
    // Folded rows are hidden from screen readers, not only from the eye.
    return AnimatedBuilder(
      animation: reveal,
      builder: (_, child) =>
          ExcludeSemantics(excluding: reveal.value == 0, child: child),
      child: _unfolding(slice, row),
    );
  }

  Widget _unfolding(Animation<double> slice, PrayerRow row) {
    return SizeTransition(
      sizeFactor: slice,
      axisAlignment: -1,
      child: FadeTransition(
        opacity: slice,
        child: SlideTransition(
          position: slice.drive(
            Tween(begin: const Offset(0, -0.25), end: Offset.zero),
          ),
          child: row,
        ),
      ),
    );
  }
}
