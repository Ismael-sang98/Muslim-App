import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/utils/localized_names.dart';
import 'package:namaz_vakti/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';

void main() {
  group('localized names', () {
    test('months differ per language and are 1-indexed', () {
      expect(localizedMonth('tr', 7), 'Temmuz');
      expect(localizedMonth('en', 7), 'July');
      expect(localizedMonth('fr', 7), 'juillet');
      expect(localizedMonth('tr', 0), ''); // out of range
      expect(localizedMonth('tr', 13), '');
    });

    test('weekdays: 1=Monday … 7=Sunday', () {
      expect(localizedWeekdayShort('tr', 1), 'Pzt');
      expect(localizedWeekdayFull('en', 6), 'Saturday');
      expect(localizedWeekdayFull('fr', 7), 'dimanche');
    });

    test('compass points localize (TR K/G/D/B, FR uses O/SO/NO)', () {
      expect(compassLabel('tr', 'N'), 'K');
      expect(compassLabel('tr', 'W'), 'B');
      expect(compassLabel('tr', 'SW'), 'GB');
      expect(compassLabel('fr', 'W'), 'O');
      expect(compassLabel('fr', 'NW'), 'NO');
      expect(compassLabel('en', 'W'), 'W'); // English unchanged
    });

    test('prayerName resolves via AppLocalizations per language', () {
      final tr = lookupAppLocalizations(const Locale('tr'));
      final en = lookupAppLocalizations(const Locale('en'));
      expect(prayerName(tr, 'ogle'), 'Öğle');
      expect(prayerName(en, 'ogle'), 'Dhuhr');
      expect(prayerName(tr, 'unknown'), 'unknown'); // fallback
    });
  });
}
