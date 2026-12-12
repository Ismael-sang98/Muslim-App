import 'dart:async';

import '../api/app_exception.dart';
import '../log/app_log.dart';

/// What a replanning run must refresh.
enum ScheduleScope {
  /// Only the persistent notification (the next prayer changed).
  persistentOnly,

  /// `cancelAll` + every alarm of the window + persistent notification.
  full;

  /// The wider of two scopes: a pending full run is never downgraded.
  ScheduleScope merge(ScheduleScope other) =>
      index >= other.index ? this : other;
}

/// Serialised, coalescing replanning (TX-03, fixes DEF-03; docs/03 §2.3).
///
/// At most one run executes at a time, so two `cancelAll()` never overlap.
/// Requests arriving during a run collapse into one pending slot: the run
/// that follows reads the latest settings and cache, and its scope is the
/// widest requested. No request is ever lost.
class NotificationScheduler {
  NotificationScheduler(this._run);

  final Future<void> Function(ScheduleScope scope) _run;

  ScheduleScope? _pending;
  Future<void>? _running;

  /// Whether a run is executing.
  bool get isRunning => _running != null;

  /// Asks for a replanning (INV-07 triggers). Completes when the run that
  /// covers this request has finished.
  Future<void> request([ScheduleScope scope = ScheduleScope.full]) {
    final pending = _pending;
    _pending = pending == null ? scope : pending.merge(scope);
    return _running ??= _drain().whenComplete(() => _running = null);
  }

  Future<void> _drain() async {
    while (_pending != null) {
      final scope = _pending!;
      _pending = null;
      try {
        await _run(scope);
      } on Object catch (error, stack) {
        // One failed run must not block the next request.
        AppLog.e(
          'Notification planning failed',
          code: AppErrorCode.platformChannelFailed,
          error: error,
          stackTrace: stack,
          name: 'NotificationScheduler',
        );
      }
    }
  }
}
