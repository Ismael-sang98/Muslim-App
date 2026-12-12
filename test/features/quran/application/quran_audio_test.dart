import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/api/quran_api_service.dart';
import 'package:namaz_vakti/core/audio/media_controls.dart';
import 'package:namaz_vakti/core/audio/quran_audio_handler.dart';
import 'package:namaz_vakti/core/audio/quran_audio_player.dart';
import 'package:namaz_vakti/features/quran/application/full_surah_audio_notifier.dart';
import 'package:namaz_vakti/features/quran/application/quran_audio_providers.dart';
import 'package:namaz_vakti/features/quran/application/quran_providers.dart';
import 'package:namaz_vakti/features/quran/application/verse_audio_notifier.dart';
import 'package:namaz_vakti/features/quran/data/local_surah_audio.dart';
import 'package:namaz_vakti/features/quran/data/quran_cache_store.dart';
import 'package:namaz_vakti/features/quran/domain/audio_catalog.dart';

import '../../../helpers/fake_audio.dart';
import '../../../helpers/fake_quran.dart';

FullSurahTrack track(int id, {bool available = true}) => FullSurahTrack(
  chapterId: id,
  name: 'Surah $id',
  arabicName: 'سورة $id',
  url: available ? 'https://cdn/$id.mp3' : null,
);

void main() {
  late FakeAudioPlayer player;
  late FakeQuranApi api;
  late InMemoryQuranCacheStore store;
  late FakeLocalSurahAudio local;

  setUp(() {
    player = FakeAudioPlayer();
    api = FakeQuranApi();
    store = InMemoryQuranCacheStore();
    local = FakeLocalSurahAudio();
  });

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        quranAudioPlayerProvider.overrideWithValue(player),
        quranApiServiceProvider.overrideWithValue(api),
        quranCacheStoreProvider.overrideWithValue(store),
        quranConnectivityProvider.overrideWith((_) => const Stream.empty()),
        localSurahAudioProvider.overrideWithValue(local),
        audioClockProvider.overrideWithValue(() => DateTime(2026, 12, 12)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<void> playSurah(
    ProviderContainer c,
    FullSurahTrack first,
    List<FullSurahTrack> tracks,
  ) => c
      .read(fullSurahAudioProvider.notifier)
      .playTrack(
        track: first,
        tracks: tracks,
        reciterId: 7,
        reciterName: 'Reciter',
      );

  Future<void> playVerses(
    ProviderContainer c, {
    required String from,
    required Map<String, String> urls,
    int surahId = 1,
    List<String>? order,
  }) => c
      .read(verseAudioProvider.notifier)
      .playChapter(
        startVerseKey: from,
        chapterId: surahId,
        reciterId: 7,
        surahName: 'Surah $surahId',
        urls: urls,
        verseOrder: order ?? urls.keys.toList(),
      );

  group('media controls (TX-10)', () {
    test(
      'DEF-04: opening a surah does not steal media controls from full-surah '
      'playback',
      () async {
        final c = container();
        await playSurah(c, track(1), [track(1), track(2)]);
        final controls = player.ownership.callbacks;
        expect(player.controlsOwner, AudioPlaybackOwner.fullSurah);

        // The reader builds the verse mode, then disposes it on close.
        final reader = c.listen(verseAudioProvider, (_, _) {});
        expect(player.controlsOwner, AudioPlaybackOwner.fullSurah);
        reader.close();
        c.invalidate(verseAudioProvider);
        await settle();

        expect(player.controlsOwner, AudioPlaybackOwner.fullSurah);
        expect(player.ownership.callbacks, same(controls));
        expect(c.read(fullSurahAudioProvider).isActive, isTrue);
      },
    );

    test('a mode claims the controls only when it starts playing', () {
      final c = container();
      c.read(verseAudioProvider);
      c.read(fullSurahAudioProvider);
      expect(player.controlsOwner, isNull);
    });

    test('stopping frees the controls', () async {
      final c = container();
      await playVerses(c, from: '1:1', urls: {'1:1': 'u1'});
      await c.read(verseAudioProvider.notifier).stop();
      expect(player.controlsOwner, isNull);
      expect(c.read(verseAudioProvider).isActive, isFalse);
    });
  });

  group('mutual exclusion (PRD M10.3)', () {
    test('playing a verse stops the full surah', () async {
      final c = container();
      await playSurah(c, track(1), [track(1)]);
      await playVerses(c, from: '1:1', urls: {'1:1': 'u1'});
      expect(c.read(fullSurahAudioProvider).isActive, isFalse);
      expect(c.read(verseAudioProvider).currentVerseKey, '1:1');
      expect(player.controlsOwner, AudioPlaybackOwner.verse);
      expect(player.stopCalls, 1);
    });

    test('playing a surah stops the verse mode', () async {
      final c = container();
      await playVerses(c, from: '1:1', urls: {'1:1': 'u1'});
      await playSurah(c, track(2), [track(2)]);
      expect(c.read(verseAudioProvider).isActive, isFalse);
      expect(c.read(fullSurahAudioProvider).chapterId, 2);
      expect(player.controlsOwner, AudioPlaybackOwner.fullSurah);
    });

    test('a completion is ignored by the mode that does not own it', () async {
      final c = container();
      c.read(verseAudioProvider);
      await playSurah(c, track(1), [track(1), track(2)]);
      player.complete();
      await settle();
      expect(c.read(verseAudioProvider).isActive, isFalse);
      expect(player.played.last, 'https://cdn/2.mp3');
    });
  });

  group('full-surah auto-advance (PRD M10.2)', () {
    test(
      'skips unavailable tracks, plays downloaded ones, stops at the end',
      () async {
        local.files[7] = {3};
        final tracks = [
          track(1),
          track(2, available: false),
          track(3, available: false),
          track(4),
        ];
        final c = container();
        await playSurah(c, tracks.first, tracks);

        player.complete();
        await settle();
        expect(
          player.played.last,
          Uri.file('/data/quran_audio/7/3.mp3').toString(),
        );
        expect(c.read(fullSurahAudioProvider).chapterId, 3);

        player.complete();
        await settle();
        expect(c.read(fullSurahAudioProvider).chapterId, 4);

        player.complete();
        await settle();
        expect(c.read(fullSurahAudioProvider).isActive, isFalse);
        expect(player.controlsOwner, isNull);
      },
    );

    test('previous skips back over unavailable tracks', () async {
      final tracks = [track(1), track(2, available: false), track(3)];
      final c = container();
      await playSurah(c, tracks.last, tracks);
      await c.read(fullSurahAudioProvider.notifier).playPrevious();
      expect(c.read(fullSurahAudioProvider).chapterId, 1);
    });

    test('a track with neither file nor URL is not played', () async {
      final c = container();
      await playSurah(c, track(2, available: false), [track(2)]);
      expect(player.played, isEmpty);
      expect(c.read(fullSurahAudioProvider).isActive, isFalse);
    });
  });

  group('full-surah bookmark (PRD M10.2)', () {
    test('saved at track start and restored by a new session', () async {
      final c = container();
      await playSurah(c, track(36), [track(36)]);
      final saved = c.read(fullSurahBookmarkProvider);
      expect(saved?.chapterId, 36);
      expect(saved?.reciterName, 'Reciter');

      final next = container();
      expect(next.read(fullSurahBookmarkProvider)?.chapterId, 36);
    });

    test('every 3 s while playing, and on pause', () {
      fakeAsync((async) {
        final c = container();
        player.duration = const Duration(minutes: 20);
        unawaited(playSurah(c, track(36), [track(36)]));
        async.flushMicrotasks();
        player.emit(
          const PlayerStatus(playing: true, phase: PlayerPhase.ready),
        );
        player.position = const Duration(seconds: 30);
        async.elapse(const Duration(seconds: 3));
        expect(
          c.read(fullSurahBookmarkProvider)?.position,
          const Duration(seconds: 30),
        );

        player.position = const Duration(seconds: 31);
        unawaited(c.read(fullSurahAudioProvider.notifier).togglePause());
        async.flushMicrotasks();
        expect(
          c.read(fullSurahBookmarkProvider)?.position,
          const Duration(seconds: 31),
        );
      });
    });

    test('resuming starts at the saved position', () async {
      final c = container();
      await c
          .read(fullSurahAudioProvider.notifier)
          .playTrack(
            track: track(36),
            tracks: [track(36)],
            reciterId: 7,
            reciterName: 'Reciter',
            initialPosition: const Duration(minutes: 12),
          );
      expect(player.lastInitialPosition, const Duration(minutes: 12));
    });
  });

  group('verse mode (PRD M10.1)', () {
    test('a verse without URL is skipped', () async {
      final c = container();
      await playVerses(
        c,
        from: '1:2',
        urls: {'1:1': 'u1', '1:3': 'u3'},
        order: ['1:1', '1:2', '1:3'],
      );
      expect(player.played, ['u3']);
      expect(c.read(verseAudioProvider).currentVerseKey, '1:3');
    });

    test('the end of a surah moves on to the next one', () async {
      api.verseUrls[2] = {'2:2': 'v2', '2:1': 'v1'};
      final c = container();
      await playVerses(c, from: '1:1', urls: {'1:1': 'u1'});
      player.complete();
      await settle();
      await settle();
      final state = c.read(verseAudioProvider);
      expect(state.chapterId, 2);
      expect(state.currentVerseKey, '2:1');
      expect(state.surahName, 'Surah 2');
      expect(player.played.last, 'v1');
    });

    test('stops after surah 114', () async {
      final c = container();
      await playVerses(c, from: '114:6', urls: {'114:6': 'u'}, surahId: 114);
      player.complete();
      await settle();
      expect(c.read(verseAudioProvider).isActive, isFalse);
    });

    test('a playback error stops without skipping', () async {
      final c = container();
      await playVerses(c, from: '1:1', urls: {'1:1': 'u1', '1:2': 'u2'});
      player.fail(Exception('network'));
      await settle();
      final state = c.read(verseAudioProvider);
      expect(state.currentVerseKey, '1:1');
      expect(state.isPlaying, isFalse);
      expect(player.played, ['u1']);
    });
  });
}
