import 'dart:io';

import 'package:flutter/services.dart';

/// The native WorkManager queue for complete-surah downloads (TRD §4,
/// `QuranDownloadManager.kt`). The channel name never changes.
class QuranDownloadChannel {
  const QuranDownloadChannel();

  static const _channel = MethodChannel('namaz_vakti/quran_downloads');

  /// The queue only exists on Android.
  bool get isSupported => Platform.isAndroid;

  /// `{status, required_bytes?, available_bytes?}`.
  Future<Map<String, Object?>> start({
    required List<Map<String, Object?>> entries,
    required bool wifiOnly,
    required Map<String, String> labels,
  }) async {
    final result = await _channel.invokeMapMethod<String, Object?>('start', {
      'entries': entries,
      'wifi_only': wifiOnly,
      'labels': labels,
    });
    return result ?? const {'status': 'empty'};
  }

  Future<void> pause() => _channel.invokeMethod<void>('pause');

  Future<void> resume() => _channel.invokeMethod<void>('resume');

  Future<void> cancel() => _channel.invokeMethod<void>('cancel');

  /// `{status, queue, total, completed, progress, current_chapter, wifi_only}`.
  Future<Map<String, Object?>> state() async {
    final result = await _channel.invokeMapMethod<String, Object?>('getState');
    return result ?? const {'status': 'idle'};
  }
}
