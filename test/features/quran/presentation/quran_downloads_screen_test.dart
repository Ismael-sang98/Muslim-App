import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/features/quran/data/quran_download_repository.dart';
import 'package:namaz_vakti/features/quran/domain/audio_catalog.dart';
import 'package:namaz_vakti/features/quran/domain/download_queue.dart';
import 'package:namaz_vakti/features/quran/presentation/screens/quran_downloads_screen.dart';
import 'package:namaz_vakti/features/settings/data/settings_repository.dart';

import '../../../helpers/fake_downloads.dart';
import '../../../helpers/fake_settings.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeQuranDownloadRepository repo;
  final tracks = [
    track(1),
    track(2),
    track(3),
    const FullSurahTrack(
      chapterId: 4,
      name: 'Surah 4',
      arabicName: '',
      url: null,
    ),
  ];

  setUp(() {
    repo = FakeQuranDownloadRepository()..files[7] = {3: 4096};
  });

  Future<void> pumpDownloads(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      QuranDownloadsScreen(
        reciterId: 7,
        reciterName: 'Mishari',
        tracks: tracks,
      ),
      locale: const Locale('fr'),
      theme: AppTheme.lightTheme,
      overrides: [
        quranDownloadRepositoryProvider.overrideWithValue(repo),
        settingsRepositoryProvider.overrideWithValue(
          InMemorySettingsRepository(),
        ),
      ],
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  /// Unmounting stops the poll timer (DEF-15).
  Future<void> unmount(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox());

  FilledButton downloadButton(WidgetTester tester) => tester.widget(
    find.ancestor(
      of: find.text('Télécharger'),
      matching: find.byWidgetPredicate((w) => w is FilledButton),
    ),
  );

  testWidgets('ADR 0004: the action bar is always there, download disabled '
      'without a selection', (tester) async {
    await pumpDownloads(tester);
    expect(find.text('Disponible hors ligne'), findsOneWidget);
    expect(downloadButton(tester).onPressed, isNull);
    await tester.tap(find.text('1. Surah 1'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('1 sourates sélectionnées'), findsOneWidget);
    expect(downloadButton(tester).onPressed, isNotNull);
    await unmount(tester);
  });

  testWidgets('« select visible » ticks available, not downloaded surahs', (
    tester,
  ) async {
    await pumpDownloads(tester);
    await tester.tap(find.byTooltip('Tout sélectionner'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('2 sourates sélectionnées'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('confirmed download queues the selection natively', (
    tester,
  ) async {
    await pumpDownloads(tester);
    await tester.tap(find.text('2. Surah 2'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Télécharger'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Commencer'));
    await tester.pump(const Duration(seconds: 1));
    expect(repo.starts.single.chapters, [2]);
    expect(find.text('En file d’attente'), findsOneWidget);
    expect(downloadButton(tester).onPressed, isNull);
    repo.queue = const DownloadQueueState();
    await unmount(tester);
  });

  testWidgets('a paused queue shows its card; selection and delete-all are '
      'locked', (tester) async {
    repo.queue = const DownloadQueueState(
      status: DownloadQueueStatus.paused,
      pending: [QueuedSurah(reciterId: 7, chapterId: 2, name: 'Surah 2')],
      total: 2,
      completed: 1,
    );
    await pumpDownloads(tester);
    expect(find.text('File de téléchargement en pause'), findsOneWidget);
    expect(find.text('50 %'), findsOneWidget);
    await tester.tap(find.byTooltip('Reprendre les téléchargements'));
    await tester.pump(const Duration(seconds: 1));
    expect(repo.calls, ['resume']);
    final deleteAll = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Supprimer tous les téléchargements'),
        matching: find.byType(IconButton),
      ),
    );
    expect(deleteAll.onPressed, isNull);
    await tester.tap(find.text('1. Surah 1'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('0 sourates sélectionnées'), findsOneWidget);
    repo.queue = const DownloadQueueState();
    await unmount(tester);
  });
}
