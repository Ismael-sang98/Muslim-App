import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../application/settings_notifier.dart';
import 'widgets/about_section.dart';
import 'widgets/appearance_section.dart';
import 'widgets/language_section.dart';
import 'widgets/location_section.dart';
import 'widgets/notifications_section.dart';
import 'widgets/reminder_section.dart';

/// Settings tab (docs/05 §3 `Settings`, docs/01 M5): six sections.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const List<Widget> _sections = [
    AppearanceSection(),
    LanguageSection(),
    LocationSection(),
    ReminderSection(),
    NotificationsSection(),
    AboutSection(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final city = settings.provinceName.isNotEmpty
        ? settings.provinceName
        : settings.districtName;
    return AppScaffold(
      inShell: true,
      body: Builder(
        builder: (context) {
          final entrance = AppMotion.of(context, AppMotion.entrance);
          return Column(
            children: [
              AppTopBar.tab(
                title: AppLocalizations.of(context).settings,
                subtitle: city,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenMargin,
                    0,
                    AppSpacing.screenMargin,
                    AppSpacing.space24,
                  ),
                  children: [
                    for (final (index, section) in _sections.indexed)
                      section
                          .animate(delay: AppMotion.stagger(index))
                          .fadeIn(duration: entrance, curve: AppMotion.curve)
                          .slideY(
                            begin: AppMotion.entranceRise,
                            duration: entrance,
                            curve: AppMotion.curve,
                          ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
