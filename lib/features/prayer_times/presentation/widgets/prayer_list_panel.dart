import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/localized_names.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/prayer_row.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/daily_prayer_times.dart';
import '../../domain/prayer_key.dart';

/// "Today's prayers": the six markers of the day (ADR 0004 order, docs/05
/// §3 `PrayerHome`).
class PrayerListPanel extends StatelessWidget {
  const PrayerListPanel({
    super.key,
    required this.today,
    required this.now,
    required this.current,
    required this.next,
  });

  final DailyPrayerTimes today;
  final DateTime now;
  final PrayerKey? current;
  final PrayerKey? next;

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
    final palette = AppPalette.of(context);
    return GlassCard(
      blur: GlassCard.blurSubtle,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space24),
            child: Semantics(
              header: true,
              child: Text(
                l10n.todayPrayers.toUpperCase(),
                style: AppTypography.overline.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.space8),
          for (final (index, key) in PrayerKey.values.indexed)
            PrayerRow(
                  name: prayerName(l10n, key.id),
                  time: today.timeOf(key),
                  status: _statusOf(key),
                )
                .animate(delay: AppMotion.of(context, AppMotion.stagger(index)))
                .fadeIn(
                  duration: AppMotion.of(context, AppMotion.entrance),
                  curve: AppMotion.curve,
                ),
        ],
      ),
    );
  }
}
