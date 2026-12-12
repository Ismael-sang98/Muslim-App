import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/hadith/domain/hadith.dart';
import 'package:namaz_vakti/features/hadith/domain/hadith_rules.dart';

import '../../../helpers/fake_clock.dart';

List<Hadith> _numbered(int count) => [
  for (var i = 1; i <= count; i++) Hadith(number: i, text: 'Hadith $i'),
];

void main() {
  group('dailyHadith (PRD §5.9)', () {
    test('2026-12-11 is dayOfYear 344 (base 0)', () {
      final items = _numbered(400);
      expect(dailyHadith(items, referenceNow)?.number, 345);
    });

    test('1 January picks the first item, then wraps modulo |items|', () {
      final items = _numbered(10);
      expect(dailyHadith(items, DateTime(2026))?.number, 1);
      // 344 mod 10 = 4 → fifth item.
      expect(dailyHadith(items, referenceNow)?.number, 5);
    });

    test('hadiths without text are not candidates', () {
      final items = [
        const Hadith(number: 1, text: ''),
        const Hadith(number: 2, text: 'Two'),
        const Hadith(number: 3, text: ''),
        const Hadith(number: 4, text: 'Four'),
      ];
      // items = [2, 4]; 344 mod 2 = 0.
      expect(dailyHadith(items, referenceNow)?.number, 2);
    });

    test('no readable hadith gives null', () {
      expect(
        dailyHadith(const [Hadith(number: 1, text: '')], referenceNow),
        isNull,
      );
      expect(dailyHadith(const [], referenceNow), isNull);
    });

    test('the clock time does not change the day', () {
      final items = _numbered(400);
      expect(
        dailyHadith(items, DateTime(2026, 12, 11, 23, 59))?.number,
        dailyHadith(items, DateTime(2026, 12, 11))?.number,
      );
    });
  });

  group('resolveEdition (PRD M12.1)', () {
    test('an edition of the language is used as is', () {
      expect(resolveEdition('tr', 'bukhari'), (
        id: 'tur-bukhari',
        usedFallback: false,
      ));
      expect(resolveEdition('fr', 'muslim'), (
        id: 'fra-muslim',
        usedFallback: false,
      ));
    });

    test('tr/qudsi and fr/nawawi fall back to English', () {
      expect(resolveEdition('tr', 'qudsi'), (
        id: 'eng-qudsi',
        usedFallback: true,
      ));
      expect(resolveEdition('fr', 'nawawi'), (
        id: 'eng-nawawi',
        usedFallback: true,
      ));
    });

    test('an unknown collection resolves to null', () {
      expect(resolveEdition('en', 'unknown'), isNull);
    });
  });

  group('HadithSearchIndex', () {
    final index = HadithSearchIndex(const [
      Hadith(number: 1, text: 'Sabır imandan bir parçadır'),
      Hadith(number: 12, text: 'Kolaylaştırınız, zorlaştırmayınız'),
      Hadith(number: 120, text: 'Hadith with 12 inside'),
      Hadith(number: 7, text: ''),
    ]);

    test('a blank query lists every readable hadith', () {
      expect(index.search('  ').map((h) => h.number), [1, 12, 120]);
    });

    test('text search ignores case and Turkish letters', () {
      expect(index.search('SABIR').map((h) => h.number), [1]);
      expect(index.search('kolaylastiriniz').map((h) => h.number), [12]);
    });

    test('a number matches that hadith exactly, or texts containing it', () {
      expect(index.search('12').map((h) => h.number), [12, 120]);
      expect(index.search('120').map((h) => h.number), [120]);
    });

    test('no match gives an empty list', () {
      expect(index.search('zzz'), isEmpty);
    });
  });

  group('buildHadithRows', () {
    const sections = [
      HadithSection(number: 1, name: 'Revelation', first: 1, last: 2),
      HadithSection(number: 2, name: 'Belief', first: 3, last: 9),
    ];
    final all = _numbered(4);

    test('browsing interleaves a header before each chapter', () {
      final rows = buildHadithRows(all, all, sections, browsing: true);
      expect(rows.map(_describe), [
        'S Revelation',
        'H 1@0',
        'H 2@1',
        'S Belief',
        'H 3@2',
        'H 4@3',
      ]);
    });

    test('searching lists hadiths only, indexed in the full list', () {
      final rows = buildHadithRows(all, [all[3]], sections, browsing: false);
      expect(rows.map(_describe), ['H 4@3']);
    });

    test('indexOfNumber and indexOfSection locate reader pages', () {
      expect(indexOfNumber(all, 3), 2);
      expect(indexOfNumber(all, 99), isNull);
      expect(indexOfNumber(all, null), isNull);
      expect(indexOfSection(all, sections[1]), 2);
    });
  });

  group('HadithFontSize', () {
    test('is clamped between 12 and 22', () {
      expect(HadithFontSize.clamp(8), 12);
      expect(HadithFontSize.clamp(30), 22);
      expect(HadithFontSize.clamp(16), 16);
    });
  });

  test('hadithShareText carries the reference and the grade', () {
    expect(
      hadithShareText(
        'Sahih al-Bukhari',
        const Hadith(number: 1, text: 'Text', grade: 'Sahih'),
      ),
      'Sahih al-Bukhari #1 (Sahih)\n\nText',
    );
    expect(
      hadithShareText('Muslim', const Hadith(number: 2, text: 'T')),
      'Muslim #2\n\nT',
    );
  });

  group('HadithFavorite', () {
    const favorite = HadithFavorite(
      edition: 'tur-bukhari',
      collectionName: 'Sahih-i Buhari',
      number: 5,
      text: 'Metin',
      grade: 'Sahih',
    );

    test('key is "{edition}#{number}"', () {
      expect(favorite.key, 'tur-bukhari#5');
    });

    test('round-trips through JSON', () {
      expect(HadithFavorite.fromJson(favorite.toJson()), favorite);
    });

    test('an unusable entry is rejected', () {
      expect(HadithFavorite.fromJson('x'), isNull);
      expect(
        HadithFavorite.fromJson({'edition': '', 'number': 1, 'text': ''}),
        isNull,
      );
      expect(
        HadithFavorite.fromJson({'edition': 'e', 'number': '1', 'text': ''}),
        isNull,
      );
    });

    test('a page keeps its own edition', () {
      final page = favorite.toPage();
      expect(page.edition, 'tur-bukhari');
      expect(HadithFavorite.ofPage(page), favorite);
    });
  });

  test('HadithEdition.sectionFor finds the chapter of a number', () {
    const edition = HadithEdition(
      id: 'eng-bukhari',
      collectionName: 'Sahih al-Bukhari',
      hadiths: [],
      sections: [HadithSection(number: 1, name: 'A', first: 1, last: 7)],
    );
    expect(edition.sectionFor(7)?.name, 'A');
    expect(edition.sectionFor(8), isNull);
  });

  group('downloadFraction (ADR 0008)', () {
    test('unknown total → null (indeterminate)', () {
      expect(downloadFraction(500, -1), isNull);
      expect(downloadFraction(500, 0), isNull);
    });

    test('floored to the whole percent', () {
      expect(downloadFraction(0, 1738142), 0);
      expect(downloadFraction(608350, 1738142), 0.35);
      expect(downloadFraction(1738141, 1738142), 0.99);
      expect(downloadFraction(1738142, 1738142), 1);
    });

    test('bounded to [0, 1]', () {
      expect(downloadFraction(3000, 1000), 1);
      expect(downloadFraction(-5, 1000), 0);
    });
  });
}

String _describe(HadithRow row) => switch (row) {
  HadithSectionRow(:final section) => 'S ${section.name}',
  HadithItemRow(:final hadith, :final index) => 'H ${hadith.number}@$index',
};
