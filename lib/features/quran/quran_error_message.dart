import '../../core/api/app_exception.dart';
import '../../core/api/error_messages.dart';
import '../../l10n/app_localizations.dart';

/// Message of a failed online Quran load.
///
/// A missing or rejected quran.com key gets its dedicated message
/// (`errorQuranUnavailable`); any other failure keeps the screen's
/// historical connection message ([fallback]).
String quranErrorMessage(
  AppLocalizations l10n,
  Object error, {
  required String fallback,
}) {
  if (error is AppException &&
      (error.code == AppErrorCode.quranKeyMissing ||
          error.code == AppErrorCode.quranKeyRejected)) {
    return errorMessage(l10n, error);
  }
  return fallback;
}
