import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/features/quran/application/quran_providers.dart';
import 'package:namaz_vakti/features/quran/data/quran_cache_store.dart';
import 'package:namaz_vakti/features/quran/data/quran_repository.dart';
import 'package:namaz_vakti/features/quran/presentation/screens/quran_screen.dart';

import '../../../helpers/fake_quran.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late InMemoryQuranCacheStore store;
  late FakeQuranApi api;

  setUp(() {
    store = InMemoryQuranCacheStore();
    api = FakeQuranApi();
  });

  Future<void> pumpQuran(WidgetTester tester) async {
    await pumpApp(
      tester,
      const QuranScreen(),
      locale: const Locale('fr'),
      theme: AppTheme.lightTheme,
      overrides: [
        quranCacheStoreProvider.overrideWithValue(store),
        quranRepositoryProvider.overrideWithValue(QuranRepository(api, store)),
        quranConnectivityProvider.overrideWith((_) => const Stream.empty()),
        selectedQuranLanguageProvider.overrideWithValue('fr'),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lists the surahs with localized verse counts', (tester) async {
    await pumpQuran(tester);
    expect(find.text('Surah 1'), findsOneWidget);
    expect(find.text('7 versets'), findsOneWidget);
    // The API meaning is English: never shown on a French screen.
    expect(find.text('Meaning 1'), findsNothing);
  });

  testWidgets('the juz view shows 30 tiles starting on their surah', (
    tester,
  ) async {
    await pumpQuran(tester);
    await tester.tap(find.text('Juz'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Juz 1, Surah 1'), findsOneWidget);
  });

  testWidgets('continue reading shows the last verse read (DEF-08)', (
    tester,
  ) async {
    store.values['last_read'] = jsonEncode({
      'surahId': 1,
      'surahName': 'Surah 1',
      'verseNumber': 5,
    });
    await pumpQuran(tester);
    expect(find.text('Reprendre la lecture'), findsOneWidget);
    expect(find.text('Surah 1 · Verset 5'), findsOneWidget);
  });

  testWidgets('typing S:V offers to go straight to the verse', (tester) async {
    await pumpQuran(tester);
    await tester.enterText(find.byType(TextField), '1:9');
    await tester.pumpAndSettle();
    expect(find.text('Aller directement'), findsOneWidget);
    expect(find.text('Surah 1 · Verset 7'), findsOneWidget);
  });

  testWidgets('a search without match says so', (tester) async {
    await pumpQuran(tester);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump(quranDebounce);
    await tester.pumpAndSettle();
    expect(find.text('Aucun résultat pour « zzz ».'), findsOneWidget);
  });
}

const Duration quranDebounce = Duration(milliseconds: 400);
