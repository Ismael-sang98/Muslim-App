import 'dart:io';

import 'package:flutter/services.dart';

class BackgroundQuranDownloadService {
  static const _channel = MethodChannel('namaz_vakti/quran_downloads');

  bool get isSupported => Platform.isAndroid;

  Future<Map<String, dynamic>> start({
    required List<Map<String, dynamic>> entries,
    required bool wifiOnly,
    required Map<String, String> labels,
  }) async {
    final result = await _channel.invokeMapMethod<String, dynamic>('start', {
      'entries': entries,
      'wifi_only': wifiOnly,
      'labels': labels,
    });
    return result ?? const {'status': 'empty'};
  }

  Future<void> pause() => _channel.invokeMethod<void>('pause');

  Future<void> resume() => _channel.invokeMethod<void>('resume');

  Future<void> cancel() => _channel.invokeMethod<void>('cancel');

  Future<Map<String, dynamic>> state() async {
    final result = await _channel.invokeMapMethod<String, dynamic>('getState');
    return result ?? const {'status': 'idle'};
  }
}
