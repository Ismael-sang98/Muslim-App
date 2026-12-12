import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/segmented_choice.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/settings_notifier.dart';
import '../../domain/app_settings.dart';
import 'settings_group.dart';

/// Light / dark / system (docs/01 M5).
class AppearanceSection extends ConsumerWidget {
  const AppearanceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SettingsGroup(
      label: l10n.sectionAppearance,
      icon: Icons.palette_outlined,
      child: SegmentedChoice<AppThemeMode>(
        selected: ref.watch(settingsProvider.select((s) => s.themeMode)),
        onSelected: ref.read(settingsProvider.notifier).updateTheme,
        options: [
          ChoiceOption(
            AppThemeMode.light,
            l10n.themeLight,
            icon: Icons.wb_sunny_rounded,
          ),
          ChoiceOption(
            AppThemeMode.dark,
            l10n.themeDark,
            icon: Icons.nightlight_rounded,
          ),
          ChoiceOption(
            AppThemeMode.system,
            l10n.themeSystem,
            icon: Icons.phone_android_rounded,
          ),
        ],
      ),
    );
  }
}
