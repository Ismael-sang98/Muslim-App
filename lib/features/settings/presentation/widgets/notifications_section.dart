import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/localized_names.dart';
import '../../../../core/widgets/toggle_tile.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../prayer_times/application/prayer_providers.dart';
import '../../../prayer_times/domain/prayer_key.dart';
import '../../application/settings_notifier.dart';
import 'settings_group.dart';

/// Six per-prayer toggles with localized names and today's time, which
/// follows the day and the loaded data (DEF-08).
class NotificationsSection extends ConsumerWidget {
  const NotificationsSection({super.key});

  static const Map<PrayerKey, Color> _colors = {
    PrayerKey.imsak: AppColors.prayerImsak,
    PrayerKey.gunes: AppColors.prayerGunes,
    PrayerKey.ogle: AppColors.prayerOgle,
    PrayerKey.ikindi: AppColors.prayerIkindi,
    PrayerKey.aksam: AppColors.prayerAksam,
    PrayerKey.yatsi: AppColors.prayerYatsi,
  };

  static const Map<PrayerKey, IconData> _icons = {
    PrayerKey.imsak: Icons.brightness_3_rounded,
    PrayerKey.gunes: Icons.wb_sunny_rounded,
    PrayerKey.ogle: Icons.light_mode_rounded,
    PrayerKey.ikindi: Icons.wb_cloudy_outlined,
    PrayerKey.aksam: Icons.wb_twilight_rounded,
    PrayerKey.yatsi: Icons.nights_stay_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final today = ref.watch(todayPrayerTimesProvider(settings.districtId));
    final notifier = ref.read(settingsProvider.notifier);
    return SettingsGroup(
      label: l10n.sectionNotifications,
      icon: Icons.access_alarm_outlined,
      child: Column(
        children: [
          for (final prayer in PrayerKey.values)
            ToggleTile(
              icon: _icons[prayer]!,
              color: _colors[prayer]!,
              title: prayerName(l10n, prayer.id),
              subtitle: today?.timeOf(prayer),
              value: settings.isEnabled(prayer),
              onChanged: (enabled) =>
                  notifier.togglePrayer(prayer, enabled: enabled),
            ),
        ],
      ),
    );
  }
}
