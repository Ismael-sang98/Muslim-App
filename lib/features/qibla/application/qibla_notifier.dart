import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/location/location_repository.dart';
import '../data/compass_repository.dart';
import '../domain/qibla_rules.dart';
import '../domain/qibla_status.dart';

/// Runs the Qibla checks in the order of PRD M6.1 — compass, location
/// service, permission, position — and exposes the result as a
/// [QiblaStatus] (docs/03_APPFLOW.md §2.4).
///
/// Each check run has a number; a run overtaken by a newer one (retry,
/// resume) drops its result.
class QiblaNotifier extends AutoDisposeNotifier<QiblaStatus> {
  /// How long a fresh fix may take before the last known one is used.
  static const Duration fixTimeout = Duration(seconds: 10);

  int _run = 0;

  /// Whether the permission dialog was shown on this screen: after that, a
  /// refusal is shown as such instead of the explanation.
  bool _asked = false;

  @override
  QiblaStatus build() {
    ref.onDispose(() => _run++);
    unawaited(Future.microtask(_check));
    return const QiblaLoading();
  }

  /// Leaves the explanation, or retries after a simple refusal: shows the
  /// system permission dialog.
  Future<void> requestPermission() => _check(request: true);

  /// Runs every check again (`LOCATION_UNAVAILABLE` "Retry").
  Future<void> retry() => _check();

  /// Back to the foreground: re-checks the states the user may have fixed
  /// in the system settings (PRD M6.2).
  Future<void> onResumed() async {
    if (state.retriesOnResume) await _check();
  }

  /// The compass stream failed: nothing can be shown any more.
  void sensorFailed() {
    _run++;
    state = const QiblaNoSensor();
  }

  Future<void> openAppSettings() =>
      ref.read(locationRepositoryProvider).openAppSettings();

  Future<void> openLocationSettings() =>
      ref.read(locationRepositoryProvider).openLocationSettings();

  Future<void> _check({bool request = false}) async {
    final run = ++_run;
    bool current() => run == _run;
    void emit(QiblaStatus next) {
      if (current()) state = next;
    }

    if (state is QiblaNoSensor) return;
    emit(const QiblaLoading());
    if (!ref.read(compassRepositoryProvider).hasSensor) {
      return emit(const QiblaNoSensor());
    }
    final location = ref.read(locationRepositoryProvider);
    try {
      if (!await location.isServiceEnabled()) {
        return emit(const QiblaServiceDisabled());
      }
      var access = await location.access();
      if (!current()) return;
      if (access == LocationAccess.denied && request) {
        _asked = true;
        access = await location.requestAccess();
        if (!current()) return;
      }
      switch (access) {
        case LocationAccess.denied:
          return emit(
            _asked
                ? const QiblaPermissionDenied()
                : const QiblaPermissionRationale(),
          );
        case LocationAccess.deniedForever:
          return emit(const QiblaPermissionDeniedForever());
        case LocationAccess.granted:
          break;
      }
      final fix = await _locate(location);
      if (fix == null) return emit(const QiblaUnavailable());
      emit(
        QiblaReady(
          bearing: qiblaBearing(fix.position.latitude, fix.position.longitude),
          approximate: fix.approximate,
        ),
      );
    } on Exception {
      emit(const QiblaUnavailable());
    }
  }

  /// A fresh fix, else the last known one (approximate), else `null`.
  Future<({GeoPosition position, bool approximate})?> _locate(
    LocationRepository location,
  ) async {
    try {
      final position = await location.currentPosition(timeLimit: fixTimeout);
      return (position: position, approximate: false);
    } on DeviceException {
      final last = await location.lastKnown();
      if (last == null) return null;
      return (position: last, approximate: true);
    }
  }
}

final qiblaProvider = AutoDisposeNotifierProvider<QiblaNotifier, QiblaStatus>(
  QiblaNotifier.new,
);

/// Compass headings while the Qibla screen listens; fails with
/// `COMPASS_NO_SENSOR` when the device has no compass.
final qiblaHeadingProvider = StreamProvider.autoDispose<double>(
  (ref) =>
      ref.watch(compassRepositoryProvider).headings() ??
      Stream.error(const DeviceException(AppErrorCode.compassNoSensor)),
);

/// Where the phone points relative to the Qibla; `null` until a position
/// and a heading are both known.
typedef QiblaAlignment = ({double heading, double relative, bool aligned});

final qiblaAlignmentProvider = Provider.autoDispose<QiblaAlignment?>((ref) {
  final status = ref.watch(qiblaProvider);
  if (status is! QiblaReady) return null;
  final heading = ref.watch(qiblaHeadingProvider).valueOrNull;
  if (heading == null) return null;
  final relative = qiblaRelativeAngle(status.bearing, heading);
  return (heading: heading, relative: relative, aligned: isAligned(relative));
});

/// Whether the phone faces the Qibla; rebuilds only when that flips.
final qiblaAlignedProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(qiblaAlignmentProvider.select((a) => a?.aligned ?? false)),
);
