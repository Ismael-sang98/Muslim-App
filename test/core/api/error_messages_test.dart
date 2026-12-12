import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/api/app_exception.dart';
import 'package:namaz_vakti/core/api/error_messages.dart';
import 'package:namaz_vakti/l10n/app_localizations.dart';

const _languages = ['tr', 'en', 'fr'];

AppLocalizations _l10n(String lang) => lookupAppLocalizations(Locale(lang));

void main() {
  test('every catalog code has a non-empty message in the 3 languages', () {
    for (final lang in _languages) {
      final l10n = _l10n(lang);
      for (final code in AppErrorCode.values) {
        final message = errorMessage(l10n, ApiException(code));
        expect(message.trim(), isNotEmpty, reason: '$lang ${code.id}');
        expect(message, isNot(contains(code.id)), reason: '$lang ${code.id}');
      }
    }
  });

  test('codes are unique, stable SCREAMING_SNAKE_CASE ids', () {
    final ids = AppErrorCode.values.map((c) => c.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    for (final id in ids) {
      expect(id, matches(RegExp(r'^[A-Z]+(_[A-Z]+)*$')));
    }
  });

  test('the message depends on the code, never on the subtype', () {
    final l10n = _l10n('fr');
    const code = AppErrorCode.hiveBoxUnreadable;
    final messages = {
      errorMessage(l10n, const ApiException(code)),
      errorMessage(l10n, const StorageException(code)),
      errorMessage(l10n, const DeviceException(code)),
      errorMessage(l10n, const DomainException(code)),
    };
    expect(messages, {l10n.errorStorage});
  });

  for (final lang in _languages) {
    test('$lang: catalog keys are used as documented', () {
      final l10n = _l10n(lang);
      String m(AppErrorCode code, [Map<String, Object> params = const {}]) =>
          errorMessage(l10n, ApiException(code, params: params));

      expect(m(AppErrorCode.netOffline), l10n.errorNoInternet);
      expect(m(AppErrorCode.netTimeout), l10n.errorTimeout);
      expect(m(AppErrorCode.netServer, {'status': 502}), l10n.errorServer(502));
      expect(m(AppErrorCode.netServer), l10n.errorServer(500));
      expect(m(AppErrorCode.netRateLimited), l10n.errorRateLimited);
      expect(
        m(AppErrorCode.diyanetStructureChanged),
        l10n.errorDiyanetStructure,
      );
      expect(m(AppErrorCode.quranKeyMissing), l10n.errorQuranUnavailable);
      expect(m(AppErrorCode.quranKeyRejected), l10n.errorQuranUnavailable);
      expect(m(AppErrorCode.hiveBoxUnreadable), l10n.errorStorage);
      expect(m(AppErrorCode.compassNoSensor), l10n.noMagnetometer);
      expect(m(AppErrorCode.downloadConflict), l10n.downloadAlreadyQueued);
      expect(m(AppErrorCode.prayerNoData), l10n.noDataOffline);
      expect(
        m(AppErrorCode.downloadInsufficientStorage, {
          'required': '170 MB',
          'available': '20 MB',
        }),
        l10n.insufficientStorageForDownloads('170 MB', '20 MB'),
      );
    });
  }
}
