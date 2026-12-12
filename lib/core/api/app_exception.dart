/// Stable error codes of docs/ERROR_CATALOG.md §2.
///
/// [id] is the published `SCREAMING_SNAKE_CASE` code: it never changes once
/// released. User-facing text is resolved by `errorMessage` only.
enum AppErrorCode {
  // Network & API (ApiException) — ERROR_CATALOG §2.1.
  netOffline('NET_OFFLINE'),
  netTimeout('NET_TIMEOUT'),
  netServer('NET_SERVER'),
  netBadRequest('NET_BAD_REQUEST'),
  netRateLimited('NET_RATE_LIMITED'),
  diyanetStructureChanged('DIYANET_STRUCTURE_CHANGED'),
  prayerInvalidPayload('PRAYER_INVALID_PAYLOAD'),
  quranKeyMissing('QURAN_KEY_MISSING'),
  quranKeyRejected('QURAN_KEY_REJECTED'),
  quranPayloadInvalid('QURAN_PAYLOAD_INVALID'),
  hadithParseError('HADITH_PARSE_ERROR'),
  updateCheckFailed('UPDATE_CHECK_FAILED'),

  // Storage (StorageException) — ERROR_CATALOG §2.2.
  cacheCorrupt('CACHE_CORRUPT'),
  cacheWriteFailed('CACHE_WRITE_FAILED'),
  hiveBoxUnreadable('HIVE_BOX_UNREADABLE'),
  downloadInvalidFile('DOWNLOAD_INVALID_FILE'),

  // Device & permissions (DeviceException) — ERROR_CATALOG §2.3.
  locationServiceOff('LOCATION_SERVICE_OFF'),
  locationPermissionDenied('LOCATION_PERMISSION_DENIED'),
  locationPermissionDeniedForever('LOCATION_PERMISSION_DENIED_FOREVER'),
  locationUnavailable('LOCATION_UNAVAILABLE'),
  locationApproximate('LOCATION_APPROXIMATE'),
  cityNotDetected('CITY_NOT_DETECTED'),
  compassNoSensor('COMPASS_NO_SENSOR'),
  notificationPermissionDenied('NOTIFICATION_PERMISSION_DENIED'),
  exactAlarmDenied('EXACT_ALARM_DENIED'),
  platformChannelFailed('PLATFORM_CHANNEL_FAILED'),
  audioUnavailable('AUDIO_UNAVAILABLE'),
  audioPlaybackFailed('AUDIO_PLAYBACK_FAILED'),

  // Domain (DomainException) — ERROR_CATALOG §2.4.
  prayerNoCity('PRAYER_NO_CITY'),
  prayerNoData('PRAYER_NO_DATA'),
  downloadNoWifi('DOWNLOAD_NO_WIFI'),
  downloadInsufficientStorage('DOWNLOAD_INSUFFICIENT_STORAGE'),
  downloadFailed('DOWNLOAD_FAILED'),
  downloadConflict('DOWNLOAD_CONFLICT'),

  // Uncaught errors (ERROR_CATALOG §3.5) — silent in release.
  unexpected('UNEXPECTED');

  const AppErrorCode(this.id);

  /// Published, stable code (e.g. `NET_TIMEOUT`).
  final String id;
}

/// Single root of every error crossing the `data/` layer (ERROR_CATALOG §1).
sealed class AppException implements Exception {
  const AppException(this.code, {this.params = const {}, this.cause});

  final AppErrorCode code;

  /// Typed message parameters, e.g. `{'status': 502}`.
  final Map<String, Object> params;

  /// Original exception: never displayed, never logged in release.
  final Object? cause;

  /// Deliberately omits [cause] and [params] so nothing sensitive leaks.
  @override
  String toString() => '$runtimeType(${code.id})';
}

/// Network, HTTP or payload error.
final class ApiException extends AppException {
  const ApiException(super.code, {super.params, super.cause});
}

/// Hive or file-system error.
final class StorageException extends AppException {
  const StorageException(super.code, {super.params, super.cause});
}

/// Permission, sensor or native channel error.
final class DeviceException extends AppException {
  const DeviceException(super.code, {super.params, super.cause});
}

/// Violated business rule.
final class DomainException extends AppException {
  const DomainException(super.code, {super.params, super.cause});
}
