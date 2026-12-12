import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/quran_audio_handler.dart';
import '../../../core/log/app_log.dart';
import '../data/quran_audio_catalog_repository.dart';
import '../data/quran_audio_prefs_repository.dart';
import '../domain/audio_catalog.dart';
import '../domain/full_surah_bookmark.dart';
import 'quran_providers.dart';

/// Reciter of the verse mode, persisted (default 7, PRD M10.1).
class VerseReciterNotifier extends Notifier<int> {
  @override
  int build() =>
      ref.watch(quranAudioPrefsRepositoryProvider).readVerseReciterId();

  Future<void> select(int id) async {
    state = id;
    await ref.read(quranAudioPrefsRepositoryProvider).writeVerseReciterId(id);
  }
}

final verseReciterProvider = NotifierProvider<VerseReciterNotifier, int>(
  VerseReciterNotifier.new,
);

/// Reciter of the full-surah mode, persisted; `null` until chosen.
class ChapterReciterNotifier extends Notifier<int?> {
  @override
  int? build() =>
      ref.watch(quranAudioPrefsRepositoryProvider).readChapterReciterId();

  Future<void> select(int id) async {
    state = id;
    await ref.read(quranAudioPrefsRepositoryProvider).writeChapterReciterId(id);
  }

  /// Falls back to the first of [reciters] when the saved one is missing
  /// from the catalogue (or none was chosen yet).
  Future<void> adopt(List<ChapterReciter> reciters) async {
    if (reciters.isEmpty || reciters.any((r) => r.id == state)) return;
    await select(reciters.first.id);
  }
}

final chapterReciterProvider = NotifierProvider<ChapterReciterNotifier, int?>(
  ChapterReciterNotifier.new,
);

final verseRecitersProvider = FutureProvider.autoDispose<List<VerseReciter>>(
  (ref) => ref.watch(quranAudioCatalogRepositoryProvider).verseReciters(),
);

/// Surah reciters named in the app language.
final chapterRecitersProvider =
    FutureProvider.autoDispose<List<ChapterReciter>>(
      (ref) => ref
          .watch(quranAudioCatalogRepositoryProvider)
          .chapterReciters(ref.watch(selectedQuranLanguageProvider)),
    );

/// Verse URLs of a surah for a reciter: `(chapterId, recitationId)`.
final verseAudioUrlsProvider = FutureProvider.autoDispose
    .family<Map<String, String>, (int, int)>(
      (ref, key) => ref
          .watch(quranAudioCatalogRepositoryProvider)
          .verseAudioUrls(key.$2, key.$1),
    );

/// The 114 tracks of a surah reciter.
final fullSurahTracksProvider = FutureProvider.autoDispose
    .family<List<FullSurahTrack>, int>((ref, reciterId) async {
      final surahs = await ref.watch(chaptersProvider.future);
      final files = await ref
          .watch(quranAudioCatalogRepositoryProvider)
          .chapterAudioFiles(reciterId);
      return fullSurahTracks(surahs, files);
    });

/// The selected surah reciter's tracks, or `null` until one is known.
final selectedReciterTracksProvider =
    Provider.autoDispose<AsyncValue<List<FullSurahTrack>>?>((ref) {
      final reciterId = ref.watch(chapterReciterProvider);
      return reciterId == null
          ? null
          : ref.watch(fullSurahTracksProvider(reciterId));
    });

/// Whether the device has no network: only downloaded surahs then play.
final audioOfflineProvider = Provider.autoDispose<bool>((ref) {
  final results = ref.watch(quranConnectivityProvider).valueOrNull;
  return results != null &&
      results.every((result) => result == ConnectivityResult.none);
});

/// Kept apart from the mode states so the high-frequency position only
/// rebuilds the players.
final audioPositionProvider = StreamProvider.autoDispose<Duration>(
  (ref) => ref.watch(quranAudioPlayerProvider).positionStream,
);

final audioDurationProvider = StreamProvider.autoDispose<Duration?>(
  (ref) => ref.watch(quranAudioPlayerProvider).durationStream,
);

/// Full-surah bookmark (PRD M10.2): written at track start, every 3 s
/// while playing and on pause, seek and stop.
class FullSurahBookmarkNotifier extends Notifier<FullSurahResumeBookmark?> {
  @override
  FullSurahResumeBookmark? build() =>
      ref.watch(quranAudioPrefsRepositoryProvider).readBookmark();

  int get _now => ref.read(audioClockProvider)().millisecondsSinceEpoch;

  Future<void> saveTrack({
    required int reciterId,
    required FullSurahTrack track,
    required String reciterName,
    required Duration position,
    required Duration? duration,
  }) => _write(
    FullSurahResumeBookmark(
      reciterId: reciterId,
      chapterId: track.chapterId,
      surahName: track.name,
      reciterName: reciterName,
      position: position,
      duration: duration,
      updatedAtMilliseconds: _now,
    ),
  );

  /// Ignored unless the bookmark is already for this track.
  Future<void> savePosition({
    required int reciterId,
    required int chapterId,
    required Duration position,
    required Duration? duration,
  }) async {
    final current = state;
    if (current == null || !current.isFor(reciterId, chapterId)) return;
    await _write(
      current.withPosition(
        position: position,
        duration: duration,
        updatedAtMilliseconds: _now,
      ),
    );
  }

  Future<void> _write(FullSurahResumeBookmark bookmark) async {
    state = bookmark;
    try {
      await ref.read(quranAudioPrefsRepositoryProvider).writeBookmark(bookmark);
    } catch (error) {
      // Playback stays usable; the next save retries.
      AppLog.w(
        'bookmark write failed',
        name: 'FullSurahBookmark',
        error: error,
      );
    }
  }
}

final fullSurahBookmarkProvider =
    NotifierProvider<FullSurahBookmarkNotifier, FullSurahResumeBookmark?>(
      FullSurahBookmarkNotifier.new,
    );

/// Clock of the bookmark dates, overridable in tests.
final audioClockProvider = Provider<DateTime Function()>((_) => DateTime.now);
