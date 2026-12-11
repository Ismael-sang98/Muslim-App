import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../core/api/app_exception.dart';
import '../core/log/app_log.dart';

/// Installs the global handlers for uncaught errors (DEF-18,
/// docs/ERROR_CATALOG.md §3.5). Must run before anything that can throw.
///
/// Uncaught errors are logged as `UNEXPECTED` (silent in release, see [AppLog]) and
/// never crash the app; outside debug (profile and release) a failed widget
/// renders as empty space instead of an error box.
void installErrorHandlers() {
  FlutterError.onError = (details) {
    AppLog.e(
      'Uncaught Flutter error',
      name: 'App',
      code: AppErrorCode.unexpected,
      error: details.exception,
      stackTrace: details.stack,
    );
    if (kDebugMode) FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    AppLog.e(
      'Uncaught asynchronous error',
      name: 'App',
      code: AppErrorCode.unexpected,
      error: error,
      stackTrace: stackTrace,
    );
    return true;
  };
  if (!kDebugMode) {
    ErrorWidget.builder = (_) => const SizedBox.shrink();
  }
}
