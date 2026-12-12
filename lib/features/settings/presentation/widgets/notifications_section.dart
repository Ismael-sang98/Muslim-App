import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/localized_names.dart';
import '../../../../core/widgets/toggle_tile.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../prayer_times/application/prayer_providers.dart';
import '../../../prayer_times/domain/prayer_key.dart';
import '../../../prayer_times/presentation/prayer_visuals.dart';
import '../../application/settings_notifier.dart';
import 'settings_group.dart';

/// Six per-prayer toggles with localized names and today's time, which
/// follows the day and the loaded data (DEF-08).
class NotificationsSection extends ConsumerWidget {
  const NotificationsSection({super.key});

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
              icon: prayerIcon(prayer),
              color: prayerColor(prayer),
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
