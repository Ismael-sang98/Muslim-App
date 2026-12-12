import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/app_exception.dart';
import '../log/app_log.dart';

/// `namaz_vakti/battery` (docs/02 §4.1): battery-optimisation exemption,
/// so that exact alarms survive Doze.
class BatteryChannel {
  const BatteryChannel([
    this._channel = const MethodChannel('namaz_vakti/battery'),
  ]);

  final MethodChannel _channel;

  /// Whether the app is already exempt; `false` when the channel fails.
  Future<bool> isIgnoringBatteryOptimizations() async {
    try {
      return await _channel.invokeMethod<bool>(
            'isIgnoringBatteryOptimizations',
          ) ??
          false;
    } on Object catch (error) {
      _warn(error);
      return false;
    }
  }

  /// Opens the system exemption dialog; failures are logged and ignored.
  Future<void> requestExemption() async {
    try {
      await _channel.invokeMethod<void>('requestIgnoreBatteryOptimizations');
    } on Object catch (error) {
      _warn(error);
    }
  }

  void _warn(Object error) => AppLog.w(
    'Battery channel unavailable',
    code: AppErrorCode.platformChannelFailed,
    error: error,
    name: 'BatteryChannel',
  );
}

final batteryChannelProvider = Provider<BatteryChannel>(
  (_) => const BatteryChannel(),
);
