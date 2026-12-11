import '../../l10n/app_localizations.dart';
import 'app_exception.dart';

/// The only mapping from an [AppException] to user-facing text
/// (docs/ERROR_CATALOG.md). Raw exception messages are never displayed.
///
/// Silent codes have no dedicated message; they fall back to the generic
/// `loadingError` should one ever reach the UI.
String errorMessage(AppLocalizations l10n, AppException exception) {
  final params = exception.params;
  return switch (exception.code) {
    AppErrorCode.netOffline => l10n.errorNoInternet,
    AppErrorCode.netTimeout => l10n.errorTimeout,
    AppErrorCode.netServer => l10n.errorServer(_int(params['status']) ?? 500),
    AppErrorCode.netBadRequest => l10n.serverError,
    AppErrorCode.netRateLimited => l10n.errorRateLimited,
    AppErrorCode.diyanetStructureChanged => l10n.errorDiyanetStructure,
    AppErrorCode.prayerInvalidPayload => l10n.errorLoadingData,
    AppErrorCode.quranKeyMissing ||
    AppErrorCode.quranKeyRejected => l10n.errorQuranUnavailable,
    AppErrorCode.quranPayloadInvalid ||
    AppErrorCode.hadithParseError => l10n.loadingError,
    AppErrorCode.hiveBoxUnreadable => l10n.errorStorage,
    AppErrorCode.downloadInvalidFile ||
    AppErrorCode.downloadFailed => l10n.downloadFailed,
    AppErrorCode.locationServiceOff => l10n.locationServiceOff,
    AppErrorCode.locationPermissionDenied => l10n.locationPermissionDenied,
    AppErrorCode.locationPermissionDeniedForever => l10n.locationOpenSettings,
    AppErrorCode.locationUnavailable => l10n.locationError,
    AppErrorCode.locationApproximate => l10n.qiblaLastKnownLocationWarning,
    AppErrorCode.cityNotDetected => l10n.cityNotDetected,
    AppErrorCode.compassNoSensor => l10n.noMagnetometer,
    AppErrorCode.notificationPermissionDenied => l10n.permissionDenied,
    AppErrorCode.exactAlarmDenied => l10n.exactAlarmsDisabled,
    AppErrorCode.audioUnavailable => l10n.audioUnavailable,
    AppErrorCode.audioPlaybackFailed => l10n.connectionErrorRetry,
    AppErrorCode.prayerNoCity => l10n.cityNotSelected,
    AppErrorCode.prayerNoData => l10n.noDataOffline,
    AppErrorCode.downloadNoWifi => l10n.wifiRequiredForDownloads,
    AppErrorCode.downloadInsufficientStorage =>
      l10n.insufficientStorageForDownloads(
        '${params['required'] ?? ''}',
        '${params['available'] ?? ''}',
      ),
    AppErrorCode.downloadConflict => l10n.downloadAlreadyQueued,
    AppErrorCode.updateCheckFailed ||
    AppErrorCode.cacheCorrupt ||
    AppErrorCode.cacheWriteFailed ||
    AppErrorCode.platformChannelFailed ||
    AppErrorCode.unexpected => l10n.loadingError,
  };
}

int? _int(Object? value) => value is int ? value : null;
