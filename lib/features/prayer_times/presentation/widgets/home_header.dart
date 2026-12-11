import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/hijri_converter.dart';
import '../../../../core/utils/localized_names.dart';
import '../../../../core/widgets/offline_badge.dart';
import '../../domain/daily_prayer_times.dart';

/// Fixed top of the home screen: Gregorian and Hijri dates on the left,
/// district (+ `OfflineBadge`) on the right (docs/05 §3 `PrayerHome`).
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.today,
    required this.now,
    required this.cityName,
    required this.showOffline,
  });

  final DailyPrayerTimes? today;
  final DateTime now;
  final String cityName;
  final bool showOffline;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final gregorian =
        '${now.day.toString().padLeft(2, '0')} '
        '${localizedMonth(lang, now.month)} ${now.year}';
    final published = today?.dateHijri ?? '';
    final hijri = published.isNotEmpty
        ? published
        : HijriConverter.toHijriString(now);
    final duration = AppMotion.of(context, AppMotion.entrance);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space20,
        AppSpacing.space8,
        AppSpacing.space20,
        AppSpacing.space8,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gregorian,
                  style: AppTypography.bodySmall.copyWith(
                    color: palette.accentPositive,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  hijri,
                  style: AppTypography.body.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (cityName.isNotEmpty) _City(name: cityName, offline: showOffline),
        ],
      ),
    ).animate().fadeIn(duration: duration, curve: AppMotion.curve);
  }
}

class _City extends StatelessWidget {
  const _City({required this.name, required this.offline});

  final String name;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Flexible(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.location_on_rounded,
                size: AppIconSize.xs,
                color: palette.textPrimary,
              ),
              const SizedBox(width: AppSpacing.space4),
              Flexible(
                child: Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleSmall.copyWith(
                    color: palette.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (offline) ...[
            const SizedBox(height: AppSpacing.space4),
            const OfflineBadge(),
          ],
        ],
      ),
    );
  }
}
