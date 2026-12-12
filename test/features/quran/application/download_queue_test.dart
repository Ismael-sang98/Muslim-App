import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/api/quran_api_service.dart';
import 'package:namaz_vakti/core/audio/quran_audio_handler.dart';
import 'package:namaz_vakti/features/quran/application/download_queue_notifier.dart';
import 'package:namaz_vakti/features/quran/application/full_surah_audio_notifier.dart';
import 'package:namaz_vakti/features/quran/application/quran_audio_providers.dart';
import 'package:namaz_vakti/features/quran/application/quran_providers.dart';
import 'package:namaz_vakti/features/quran/data/local_surah_audio.dart';
import 'package:namaz_vakti/features/quran/data/quran_cache_store.dart';
import 'package:namaz_vakti/features/quran/data/quran_download_repository.dart';
import 'package:namaz_vakti/features/quran/domain/audio_catalog.dart';
import 'package:namaz_vakti/features/quran/domain/download_queue.dart';
import 'package:namaz_vakti/features/settings/data/settings_repository.dart';

import '../../../helpers/fake_audio.dart';
import '../../../helpers/fake_downloads.dart';
import '../../../helpers/fake_quran.dart';
import '../../../helpers/fake_settings.dart';

const _queued = QueuedSurah(reciterId: 7, chapterId: 2, name: 'Surah 2');

void main() {
  late FakeQuranDownloadRepository repo;
  late FakeAudioPlayer player;

  setUp(() {
    repo = FakeQuranDownloadRepository();
    player = FakeAudioPlayer();
  });

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        quranDownloadRepositoryProvider.overrideWithValue(repo),
        settingsRepositoryProvider.overrideWithValue(
          InMemorySettingsRepository(),
        ),
        quranAudioPlayerProvider.overrideWithValue(player),
        quranApiServiceProvider.overrideWithValue(FakeQuranApi()),
        quranCacheStoreProvider.overrideWithValue(InMemoryQuranCacheStore()),
        quranConnectivityProvider.overrideWith((_) => const Stream.empty()),
        localSurahAudioProvider.overrideWithValue(FakeLocalSurahAudio()),
        audioClockProvider.overrideWithValue(() => DateTime(2026, 12, 12)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  group('DEF-15: polling only while useful', () {
    test('DEF-15: no timer when idle and no screen is mounted', () {
      fakeAsync((async) {
        final c = container();
        final notifier = c.read(downloadQueueProvider.notifier);
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 5));
        expect(notifier.isPolling, isFalse);
        expect(repo.reads, 1);
      });
    });

    test('DEF-15: a mounted screen polls every 700 ms, stops when it '
        'leaves', () {
      fakeAsync((async) {
        final c = container();
        final notifier = c.read(downloadQueueProvider.notifier);
        async.flushMicrotasks();
        notifier.attachScreen();
        async.flushMicrotasks();
        final before = repo.reads;
        async.elapse(const Duration(milliseconds: 2100));
        expect(repo.reads - before, 3);
        notifier.detachScreen();
        expect(notifier.isPolling, isFalse);
        final after = repo.reads;
        async.elapse(const Duration(seconds: 5));
        expect(repo.reads, after);
      });
    });

    test('DEF-15: an active queue keeps polling without a screen, then '
        'stops once complete', () {
      fakeAsync((async) {
        repo.queue = const DownloadQueueState(
          status: DownloadQueueStatus.running,
          pending: [_queued],
          total: 1,
          currentChapter: 2,
        );
        final c = container();
        final notifier = c.read(downloadQueueProvider.notifier);
        async.flushMicrotasks();
        expect(notifier.isPolling, isTrue);
        repo.queue = const DownloadQueueState(
          status: DownloadQueueStatus.complete,
          total: 1,
          completed: 1,
        );
        async.elapse(const Duration(milliseconds: 700));
        expect(c.read(downloadQueueProvider).isComplete, isTrue);
        expect(notifier.isPolling, isFalse);
      });
    });
  });

  group('DEF-14: downloads go through the native queue', () {
    test(
      'DEF-14: a single surah is queued natively under « Wi-Fi only »',
      () async {
        final c = container();
        final notifier = c.read(downloadQueueProvider.notifier);
        await settle();
        final outcome = await notifier.start(reciterId: 7, tracks: [track(2)]);
        expect(outcome, DownloadStartOutcome.started);
        final start = repo.starts.single;
        expect((start.reciterId, start.wifiOnly), (7, true));
        expect(start.chapters, [2]);
        expect(c.read(downloadQueueProvider).holds(7, 2), isTrue);
      },
    );

    test(
      'DEF-14: a new request while a queue exists is DOWNLOAD_CONFLICT',
      () async {
        repo.queue = const DownloadQueueState(
          status: DownloadQueueStatus.paused,
          pending: [_queued],
        );
        final c = container();
        final notifier = c.read(downloadQueueProvider.notifier);
        await settle();
        expect(
          await notifier.start(reciterId: 7, tracks: [track(2)]),
          DownloadStartOutcome.conflict,
        );
        expect(repo.starts, isEmpty);
      },
    );

    test('DEF-14: deleting a surah the queue holds is refused', () async {
      repo
        ..files[7] = {2: 4096, 3: 4096}
        ..queue = const DownloadQueueState(
          status: DownloadQueueStatus.running,
          pending: [_queued],
          currentChapter: 2,
        );
      final c = container();
      final notifier = c.read(downloadQueueProvider.notifier);
      await settle();
      expect(await notifier.deleteSurah(7, 2), DownloadDeleteOutcome.conflict);
      expect(await notifier.deleteAll(7), DownloadDeleteOutcome.conflict);
      expect(repo.calls, isEmpty);
      expect(await notifier.deleteSurah(7, 3), DownloadDeleteOutcome.deleted);
      expect(repo.files[7], {2: 4096});
    });
  });

  test('deleting the playing surah stops the player first', () async {
    repo.files[7] = {1: 4096};
    final c = container();
    await c
        .read(fullSurahAudioProvider.notifier)
        .playTrack(
          track: track(1),
          tracks: [track(1)],
          reciterId: 7,
          reciterName: 'R',
        );
    await c.read(downloadQueueProvider.notifier).deleteSurah(7, 1);
    expect(player.stopCalls, greaterThan(0));
    expect(await c.read(downloadedSurahsProvider(7).future), isEmpty);
  });

  test('insufficient storage keeps the figures for the snackbar', () async {
    repo.startResult = (
      outcome: DownloadStartOutcome.insufficientStorage,
      requiredBytes: 170,
      availableBytes: 100,
    );
    final c = container();
    await settle();
    final outcome = await c
        .read(downloadQueueProvider.notifier)
        .start(reciterId: 7, tracks: [track(1)]);
    expect(outcome, DownloadStartOutcome.insufficientStorage);
    final state = c.read(downloadQueueProvider);
    expect((state.requiredBytes, state.availableBytes), (170, 100));
  });

  test('nothing available to download is « empty »', () async {
    final c = container();
    await settle();
    final outcome = await c
        .read(downloadQueueProvider.notifier)
        .start(
          reciterId: 7,
          tracks: const [
            FullSurahTrack(chapterId: 1, name: '1', arabicName: '', url: null),
          ],
        );
    expect(outcome, DownloadStartOutcome.empty);
    expect(repo.starts, isEmpty);
  });

  test('« Wi-Fi only » is saved, and frozen while a queue exists', () async {
    final c = container();
    final notifier = c.read(downloadQueueProvider.notifier);
    await settle();
    await notifier.setWifiOnly(false);
    expect(repo.savedWifiOnly, isFalse);
    expect(c.read(downloadQueueProvider).wifiOnly, isFalse);
    await notifier.start(reciterId: 7, tracks: [track(2)]);
    await notifier.setWifiOnly(true);
    expect(repo.savedWifiOnly, isFalse);
    expect(repo.starts.single.wifiOnly, isFalse);
  });

  test('a finished file refreshes the downloaded list', () async {
    repo.queue = const DownloadQueueState(
      status: DownloadQueueStatus.running,
      pending: [_queued],
      total: 1,
      currentChapter: 2,
    );
    final c = container();
    final notifier = c.read(downloadQueueProvider.notifier);
    final sub = c.listen(downloadedSurahsProvider(7), (_, _) {});
    addTearDown(sub.close);
    await settle();
    expect(await c.read(downloadedSurahsProvider(7).future), isEmpty);
    repo
      ..files[7] = {2: 4096}
      ..queue = const DownloadQueueState(
        status: DownloadQueueStatus.complete,
        total: 1,
        completed: 1,
      );
    await notifier.refresh();
    expect(await c.read(downloadedSurahsProvider(7).future), {2: 4096});
  });
}
