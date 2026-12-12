import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/segmented_choice.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/settings_notifier.dart';
import '../../domain/app_settings.dart';
import 'settings_group.dart';

/// Unified app language (TX-06): UI, content, notifications, widgets.
class LanguageSection extends ConsumerWidget {
  const LanguageSection({super.key});

  static const Map<AppLanguage, String> _flags = {
    AppLanguage.tr: '🇹🇷',
    AppLanguage.en: '🇬🇧',
    AppLanguage.fr: '🇫🇷',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final names = {
      AppLanguage.tr: l10n.langTurkish,
      AppLanguage.en: l10n.langEnglish,
      AppLanguage.fr: l10n.langFrench,
    };
    return SettingsGroup(
      label: l10n.sectionLanguage,
      icon: Icons.translate_rounded,
      child: SegmentedChoice<AppLanguage>(
        selected: ref.watch(settingsProvider.select((s) => s.language)),
        onSelected: ref.read(settingsProvider.notifier).updateLanguage,
        options: [
          for (final language in AppLanguage.values)
            ChoiceOption(language, names[language]!, leading: _flags[language]),
        ],
      ),
    );
  }
}
