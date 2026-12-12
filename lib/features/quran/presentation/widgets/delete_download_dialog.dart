import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../l10n/app_localizations.dart';

/// Asks before deleting the downloaded audio of [surahName]; `true` when
/// confirmed.
Future<bool> confirmDeleteDownload(
  BuildContext context,
  String surahName,
) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    animationStyle: AppMotion.modalStyle,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.deleteDownloadedSurahTitle),
      content: Text(l10n.deleteDownloadedSurahMessage(surahName)),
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
