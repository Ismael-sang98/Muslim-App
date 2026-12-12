import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/section_header.dart';

/// A settings section: single-colour [SectionHeader] over a `radiusXl`
/// [GlassCard] (docs/05 §3 Settings).
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    super.key,
    required this.label,
    required this.icon,
    required this.child,
  });

  final String label;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(label: label, icon: icon),
        GlassCard(
          radius: AppRadius.xl,
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: child,
        ),
      ],
    );
  }
}
