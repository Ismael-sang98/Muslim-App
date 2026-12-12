import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/features/quran/data/quran_cache_store.dart';
import 'package:namaz_vakti/features/quran/presentation/screens/favorites_screen.dart';

import '../../../helpers/fake_quran.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late InMemoryQuranCacheStore store;

  setUp(() => store = InMemoryQuranCacheStore());

  Future<void> pumpFavorites(WidgetTester tester) async {
    await pumpApp(
      tester,
      const FavoritesScreen(),
      locale: const Locale('fr'),
      theme: AppTheme.darkTheme,
      overrides: [quranCacheStoreProvider.overrideWithValue(store)],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('empty state explains how to add a favourite', (tester) async {
    await pumpFavorites(tester);
    expect(
      find.text("Vous n'avez pas encore ajouté de favoris."),
      findsOneWidget,
    );
  });

  testWidgets('DEF-06: a favourite shows the translation saved with it', (
    tester,
  ) async {
    store.values['favorites'] = jsonEncode([
      {
        'surahId': 2,
        'surahName': 'Al-Baqarah',
        'verseNumber': 255,
        'verseKey': '2:255',
        'arabic': 'ٱللَّهُ لَآ إِلَٰهَ',
        'trText': 'Allah ! Pas de divinité à part Lui',
        'lang': 'fr',
      },
    ]);
    await pumpFavorites(tester);
    expect(find.text('Al-Baqarah · Verset 255'), findsOneWidget);
    expect(find.text('Allah ! Pas de divinité à part Lui'), findsOneWidget);
  });

  testWidgets('removing a favourite can be undone', (tester) async {
    store.values['favorites'] = jsonEncode([
      {
        'surahId': 1,
        'surahName': 'Al-Fatihah',
        'verseNumber': 1,
        'verseKey': '1:1',
        'arabic': 'بِسْمِ',
        'trText': 'Au nom',
        'lang': 'fr',
      },
    ]);
    await pumpFavorites(tester);
    await tester.tap(find.byTooltip('Retirer des favoris'));
    await tester.pumpAndSettle();
    expect(find.text('Au nom'), findsNothing);
    expect(jsonDecode(store.values['favorites']!), isEmpty);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Au nom'), findsOneWidget);
  });
}
