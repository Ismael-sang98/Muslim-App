import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../l10n/app_localizations.dart';

/// Asks before deleting every downloaded surah of the reciter (PRD M11.1);
/// `true` when confirmed.
Future<bool> confirmDeleteAllDownloads(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    animationStyle: AppMotion.modalStyle,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.delete_sweep_outlined),
      title: Text(l10n.deleteAllDownloads),
      content: Text(l10n.confirmDeleteAllDownloads),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(l10n.delete),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
