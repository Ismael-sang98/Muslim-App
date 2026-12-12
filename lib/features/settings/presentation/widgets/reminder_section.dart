import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/segmented_choice.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/settings_notifier.dart';
import '../../domain/app_settings.dart';
import 'settings_group.dart';

/// Reminder delay 10 / 20 / 30 min (docs/01 M5); replans the notifications.
class ReminderSection extends ConsumerWidget {
  const ReminderSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final minutes = ref.watch(
      settingsProvider.select((s) => s.reminderMinutes),
    );
    return SettingsGroup(
      label: l10n.sectionReminder,
      icon: Icons.notifications_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.reminderDescription(minutes),
            style: AppTypography.bodySmall.copyWith(
              color: AppPalette.of(context).textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.space12),
          SegmentedChoice<int>(
            selected: minutes,
            onSelected: ref
                .read(settingsProvider.notifier)
                .updateReminderMinutes,
            options: [
              for (final option in reminderOptions)
                ChoiceOption(option, l10n.minutesShort(option)),
            ],
          ),
        ],
      ),
    );
  }
}
