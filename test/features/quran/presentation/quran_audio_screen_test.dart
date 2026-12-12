import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/api/quran_api_service.dart';
import 'package:namaz_vakti/core/audio/media_controls.dart';
import 'package:namaz_vakti/core/audio/quran_audio_handler.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/features/quran/application/quran_providers.dart';
import 'package:namaz_vakti/features/quran/data/local_surah_audio.dart';
import 'package:namaz_vakti/features/quran/data/quran_cache_store.dart';
import 'package:namaz_vakti/features/quran/data/quran_repository.dart';
import 'package:namaz_vakti/features/quran/application/download_queue_notifier.dart';
import 'package:namaz_vakti/features/quran/presentation/screens/quran_audio_screen.dart';

import '../../../helpers/fake_audio.dart';
import '../../../helpers/fake_quran.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late InMemoryQuranCacheStore store;
  late FakeQuranApi api;
  late FakeAudioPlayer player;

  setUp(() {
    store = InMemoryQuranCacheStore();
    api = FakeQuranApi()
      ..chapterReciters = [
        {'id': 7, 'name': 'Mishari Rashid'},
      ]
      ..chapterFiles = [
        {'chapter_id': 1, 'audio_url': 'https://cdn/1.mp3', 'file_size': 1},
        {'chapter_id': 3, 'audio_url': 'https://cdn/3.mp3', 'file_size': 1},
      ];
    player = FakeAudioPlayer();
  });

  Future<void> pumpAudio(WidgetTester tester) async {
    await pumpApp(
      tester,
      const QuranAudioScreen(),
      locale: const Locale('fr'),
      theme: AppTheme.lightTheme,
      overrides: [
        quranCacheStoreProvider.overrideWithValue(store),
        quranRepositoryProvider.overrideWithValue(QuranRepository(api, store)),
        quranApiServiceProvider.overrideWithValue(api),
        quranConnectivityProvider.overrideWith((_) => const Stream.empty()),
        selectedQuranLanguageProvider.overrideWithValue('fr'),
        quranAudioPlayerProvider.overrideWithValue(player),
        localSurahAudioProvider.overrideWithValue(FakeLocalSurahAudio()),
        downloadedSurahsProvider.overrideWith((_, _) async => {3: 1}),
      ],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('first reciter adopted; status icons; surah search hint', (
    tester,
  ) async {
    await pumpAudio(tester);
    expect(find.text('Mishari Rashid'), findsOneWidget);
    expect(store.values['selected_chapter_reciter'], '7');
    expect(find.text('Nom ou numéro de sourate'), findsOneWidget);
    // Surah 2 has no recording, surah 3 is on the device.
    expect(find.text('Indisponible pour ce récitateur'), findsWidgets);
    expect(find.text('Disponible hors ligne'), findsOneWidget);
  });

  testWidgets('tapping a row plays it and raises the player', (tester) async {
    await pumpAudio(tester);
    await tester.tap(find.text('Surah 1'));
    // The playing equalizer loops: pump the slide-in, not until idle.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(player.played, ['https://cdn/1.mp3']);
    expect(player.controlsOwner, AudioPlaybackOwner.fullSurah);
    expect(find.byTooltip('Arrêter'), findsOneWidget);
  });

  testWidgets('an unavailable surah does not play', (tester) async {
    await pumpAudio(tester);
    await tester.tap(find.text('Surah 2'));
    await tester.pumpAndSettle();
    expect(player.played, isEmpty);
  });

  testWidgets('search narrows the list by number', (tester) async {
    await pumpAudio(tester);
    await tester.enterText(find.byType(TextField), '3');
    await tester.pumpAndSettle();
    expect(find.text('Surah 3'), findsOneWidget);
    expect(find.text('Surah 1'), findsNothing);
  });
}
