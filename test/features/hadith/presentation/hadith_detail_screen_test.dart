import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_user_data_repository.dart';
import 'package:namaz_vakti/features/hadith/domain/hadith.dart';
import 'package:namaz_vakti/features/hadith/presentation/screens/hadith_detail_screen.dart';

import '../../../helpers/fake_hadith.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late InMemoryHadithUserData userData;

  setUp(() => userData = InMemoryHadithUserData());

  const turkish = HadithFavorite(
    edition: 'tur-bukhari',
    collectionName: 'Sahih-i Buhari',
    number: 1,
    text: 'Türkçe metin',
  );
  const english = HadithFavorite(
    edition: 'eng-qudsi',
    collectionName: 'Forty Hadith Qudsi',
    number: 1,
    text: 'English text',
  );

  Future<void> pumpReader(
    WidgetTester tester,
    List<HadithPage> pages, {
    int initialIndex = 0,
    String? collection,
  }) async {
    await pumpApp(
      tester,
      HadithDetailScreen(
        pages: pages,
        initialIndex: initialIndex,
        collection: collection,
      ),
      locale: const Locale('en'),
      theme: AppTheme.darkTheme,
      overrides: [hadithUserDataRepositoryProvider.overrideWithValue(userData)],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('DEF-05: favorite toggle uses the page\'s own edition', (
    tester,
  ) async {
    // Favourites of mixed languages, both numbered 1.
    await userData.toggle(turkish);
    await userData.toggle(english);
    await pumpReader(tester, [turkish.toPage(), english.toPage()]);

    await tester.tap(find.byTooltip('Next'));
    await tester.pumpAndSettle();
    expect(find.text('English text'), findsOneWidget);
    expect(find.text('Forty Hadith Qudsi'), findsOneWidget);

    // Un-favouriting page 2 removes the English entry, not the Turkish one.
    await tester.tap(find.byTooltip('Favorited'));
    await tester.pumpAndSettle();

    expect(userData.saved.keys, ['tur-bukhari#1']);
    expect(find.byTooltip('Favorite'), findsOneWidget);
  });

  testWidgets('a page opened from a collection is remembered', (tester) async {
    const pages = [
      (
        edition: 'eng-bukhari',
        collectionName: 'Sahih al-Bukhari',
        hadith: Hadith(number: 10, text: 'Ten'),
      ),
      (
        edition: 'eng-bukhari',
        collectionName: 'Sahih al-Bukhari',
        hadith: Hadith(number: 11, text: 'Eleven', grade: 'Sahih'),
      ),
    ];
    await pumpReader(tester, pages, collection: 'bukhari');
    expect(userData.read['bukhari'], 10);
    expect(find.text('1 / 2'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();

    expect(userData.read['bukhari'], 11);
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.text('Sahih'), findsOneWidget);
    expect(find.byTooltip('Next'), findsOneWidget);
  });

  testWidgets('favourites are not remembered as reading progress', (
    tester,
  ) async {
    await pumpReader(tester, [turkish.toPage()]);
    expect(userData.read, isEmpty);
  });
}
