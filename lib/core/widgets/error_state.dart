import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../api/app_exception.dart';
import '../api/error_messages.dart';
import 'empty_state.dart';

/// Blocking error of a screen (docs/05_UI_UX_DESIGN.md §2): the message comes
/// from `errorMessage(l10n, e)` only; a non-[AppException] error shows the
/// generic `loadingError`, never its raw text.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, this.title, this.onRetry});

  final Object error;

  /// Optional heading above the message.
  final String? title;

  /// Shows a "Retry" action when set.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = this.error;
    final message = error is AppException
        ? errorMessage(l10n, error)
        : l10n.loadingError;
    final heading = title;
    return EmptyState(
      icon: _iconFor(error),
      title: heading ?? message,
      message: heading == null ? null : message,
      actionLabel: l10n.retry,
      onAction: onRetry,
    );
  }

  static IconData _iconFor(Object error) => switch (error) {
    AppException(code: AppErrorCode.netOffline || AppErrorCode.netTimeout) =>
      Icons.wifi_off_rounded,
    StorageException() => Icons.storage_rounded,
    DeviceException() => Icons.sensors_off_rounded,
    _ => Icons.error_outline_rounded,
  };
}
