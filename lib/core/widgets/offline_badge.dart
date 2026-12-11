import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'status_chip.dart';

/// "Offline" chip shown next to data that is not fresh **and** whose last
/// refresh failed (docs/05_UI_UX_DESIGN.md §2). The caller decides when.
class OfflineBadge extends StatelessWidget {
  const OfflineBadge({super.key});

  @override
  Widget build(BuildContext context) => StatusChip(
    label: AppLocalizations.of(context).badgeOffline,
    icon: Icons.cloud_off_rounded,
  );
}
