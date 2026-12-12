import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/features/hadith/application/hadith_edition_notifier.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_api.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_cache_store.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_user_data_repository.dart';
import 'package:namaz_vakti/features/hadith/domain/hadith.dart';
import 'package:namaz_vakti/features/hadith/presentation/screens/hadith_screen.dart';
import 'package:namaz_vakti/features/hadith/presentation/widgets/collection_chips.dart';

import '../../../helpers/fake_hadith.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeHadithApi api;
  late InMemoryHadithCacheStore store;
  late InMemoryHadithUserData userData;

  setUp(() {
    api = FakeHadithApi({
      'eng-bukhari': hadithPayload(
        'Sahih al-Bukhari',
        ['Actions are by intentions', 'Faith has branches', 'Third text'],
        metadata: {
          'sections': {'1': 'Revelation', '2': 'Belief'},
          'section_details': {
            '1': {'hadithnumber_first': 1, 'hadithnumber_last': 1},
            '2': {'hadithnumber_first': 2, 'hadithnumber_last': 3},
          },
        },
      ),
      'eng-qudsi': hadithPayload('Forty Hadith Qudsi', ['Qudsi one']),
    });
    store = InMemoryHadithCacheStore();
    userData = InMemoryHadithUserData();
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    String lang = 'en',
    bool settle = true,
  }) async {
    await pumpApp(
      tester,
      const HadithScreen(),
      locale: Locale(lang),
      theme: AppTheme.darkTheme,
      overrides: <Override>[
        hadithApiProvider.overrideWithValue(api),
        hadithCacheStoreProvider.overrideWithValue(store),
        hadithUserDataRepositoryProvider.overrideWithValue(userData),
        hadithLanguageProvider.overrideWithValue(lang),
      ],
    );
    if (settle) await tester.pumpAndSettle();
  }

  testWidgets('lists the collection under its chapter headers', (tester) async {
    await pumpHome(tester);

    expect(find.text('Revelation'), findsOneWidget);
    expect(find.text('Belief'), findsOneWidget);
    expect(find.text('Actions are by intentions'), findsOneWidget);
    expect(find.text('3 hadiths'), findsOneWidget);
  });

  testWidgets('search filters by text, then by number', (tester) async {
    await pumpHome(tester);

    await tester.enterText(find.byType(TextField), 'faith');
    await tester.pumpAndSettle();
    expect(find.text('Faith has branches'), findsOneWidget);
    expect(find.text('Actions are by intentions'), findsNothing);
    // Searching shows the chapter on the card instead of headers.
    expect(find.text('Belief'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '3');
    await tester.pumpAndSettle();
    expect(find.text('Third text'), findsOneWidget);
    expect(find.text('1 hadith'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No results found'), findsOneWidget);
  });

  testWidgets('a collection missing in Turkish shows English with a badge', (
    tester,
  ) async {
    api.payloads['tur-bukhari'] = hadithPayload('Sahih-i Buhari', ['Bir']);
    await pumpHome(tester, lang: 'tr');

    // Qudsi carries the « EN » mark and opens the English edition.
    final qudsi = find.text('Al-Hadith al-Qudsi');
    await tester.scrollUntilVisible(
      qudsi,
      200,
      scrollable: find.descendant(
        of: find.byType(CollectionChips),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('EN'), findsWidgets);
    await tester.tap(qudsi);
    await tester.pumpAndSettle();

    expect(find.text('Qudsi one'), findsOneWidget);
    expect(api.fetched.last, 'eng-qudsi');
    expect(find.byIcon(Icons.translate_rounded), findsOneWidget);
  });

  testWidgets('the star saves under the shown edition; favourites list it', (
    tester,
  ) async {
    await pumpHome(tester);

    await tester.tap(find.byTooltip('Add to favorites').first);
    await tester.pumpAndSettle();
    expect(userData.saved.keys, ['eng-bukhari#1']);

    await tester.tap(find.byTooltip('Favorites'));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsNothing);
    expect(find.text('Actions are by intentions'), findsOneWidget);
    expect(find.text('Faith has branches'), findsNothing);
  });

  testWidgets('empty favourites explain how to add one', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.byTooltip('Favorites'));
    await tester.pumpAndSettle();
    expect(find.text('No favorite hadiths yet'), findsOneWidget);
  });

  testWidgets('a failed load offers a retry', (tester) async {
    api.payloads.clear();
    await pumpHome(tester);

    expect(find.text('Retry'), findsOneWidget);
    api.payloads['eng-bukhari'] = hadithPayload('Sahih al-Bukhari', ['Back']);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Back'), findsOneWidget);
  });

  testWidgets('a first download shows its progress, then the list', (
    tester,
  ) async {
    api
      ..progress = [(35, 100)]
      ..gate = Completer<void>();
    await pumpHome(tester, settle: false);
    await tester.pump();

    expect(find.text('Downloading the collection… 35%'), findsOneWidget);
    expect(
      find.text('Only once: it will then be available offline.'),
      findsOneWidget,
    );
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, isNotNull);

    api.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Revelation'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('an unknown size shows an indeterminate bar', (tester) async {
    api
      ..progress = [(4096, -1)]
      ..gate = Completer<void>();
    await pumpHome(tester, settle: false);
    await tester.pump();

    expect(find.text('Downloading the collection…'), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, isNull);
    api.gate!.complete();
    await tester.pumpAndSettle();
  });

  test('HadithFavorite keys stay "{edition}#{number}"', () {
    expect(HadithFavorite.keyFor('eng-bukhari', 1), 'eng-bukhari#1');
  });
}
