import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'status_chip.dart';

/// Tells the reader that a hadith collection is shown in English because it
/// is unavailable in their language (docs/05_UI_UX_DESIGN.md §2).
class FallbackBadge extends StatelessWidget {
  const FallbackBadge({super.key});

  @override
  Widget build(BuildContext context) => StatusChip(
    label: AppLocalizations.of(context).collectionUnavailableInLang,
    icon: Icons.translate_rounded,
  );
}
