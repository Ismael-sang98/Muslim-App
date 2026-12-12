import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/download_rules.dart';

/// Asks before queuing [count] surahs of about [bytes] (PRD M11.1); `true`
/// when confirmed.
Future<bool> confirmBatchDownload(
  BuildContext context, {
  required int count,
  required int bytes,
}) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    animationStyle: AppMotion.modalStyle,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.download_for_offline_outlined),
      title: Text(l10n.confirmBatchDownloadTitle),
      content: Text(
        l10n.confirmBatchDownloadMessage(count, formatStorageSize(bytes)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(l10n.startDownload),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
