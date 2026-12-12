import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/external_links.dart';
import '../../../core/theme/app_motion.dart';
import '../../../l10n/app_localizations.dart';
import '../application/app_update.dart';
import '../domain/app_release.dart';

/// docs/01 M13: offers a newer release once per process, silently does
/// nothing otherwise.
Future<void> offerUpdate(BuildContext context, WidgetRef ref) async {
  final release = await ref.read(availableUpdateProvider.future);
  if (release == null || !context.mounted) return;
  if (!ref.read(updatePromptedProvider.notifier).claim()) return;
  final current = await ref.read(installedVersionProvider.future);
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    animationStyle: AppMotion.modalStyle,
    builder: (_) => UpdateDialog(release: release, current: current),
  );
}

class UpdateDialog extends StatelessWidget {
  const UpdateDialog({super.key, required this.release, required this.current});

  final AppRelease release;
  final String current;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.updateAvailableTitle),
      content: Text(l10n.updateAvailableBody(release.version, current)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.updateLater),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(context);
            unawaited(openExternal(release.downloadUrl));
          },
          child: Text(l10n.updateNow),
        ),
      ],
    );
  }
}
