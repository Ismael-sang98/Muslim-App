import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../about_screen.dart';
import 'settings_group.dart';
import 'settings_link_tile.dart';

/// Entry to the About page.
class AboutSection extends StatelessWidget {
  const AboutSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SettingsGroup(
      label: l10n.sectionAbout,
      icon: Icons.info_outline_rounded,
      child: SettingsLinkTile(
        icon: Icons.info_outline_rounded,
        label: l10n.about,
        value: l10n.aboutApp,
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const AboutScreen())),
      ),
    );
  }
}
