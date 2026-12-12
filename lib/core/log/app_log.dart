import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../api/app_exception.dart';

/// The only logging entry point (docs/06_CODING_RULES.md §4.2).
///
/// Every method is a no-op in release builds. Never pass the quran.com API
/// key, GPS coordinates, search text, favourite contents or absolute file
/// paths.
abstract final class AppLog {
  static const int _debug = 500;
  static const int _warning = 900;
  static const int _error = 1000;

  /// Debug trace.
  static void d(String message, {required String name}) =>
      _write(_debug, message, name: name);

  /// Recoverable anomaly, optionally tagged with its catalog [code].
  static void w(
    String message, {
    required String name,
    AppErrorCode? code,
    Object? error,
  }) => _write(_warning, message, name: name, code: code, error: error);

  /// Failure, optionally tagged with its catalog [code].
  static void e(
    String message, {
    required String name,
    AppErrorCode? code,
    Object? error,
    StackTrace? stackTrace,
  }) => _write(
    _error,
    message,
    name: name,
    code: code,
    error: error,
    stackTrace: stackTrace,
  );

  static void _write(
    int level,
    String message, {
    required String name,
    AppErrorCode? code,
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (kReleaseMode) return;
    developer.log(
      code == null ? message : '[${code.id}] $message',
      name: name,
      level: level,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
