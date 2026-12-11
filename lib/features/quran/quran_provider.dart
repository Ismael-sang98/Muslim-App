import 'dart:async';
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../../core/api/app_exception.dart';
import '../../core/api/quran_api_service.dart';
import '../../core/audio/quran_audio_handler.dart';
import '../../core/config/quran_translation_id.dart';
import '../../core/hive/hive_service.dart';
import '../../core/utils/quran_cache_utils.dart';
import '../settings/settings_provider.dart';

// Global bottom-nav index — lets any screen switch tabs
final activeTabProvider = StateProvider<int>((ref) => 0);

// Quran translation language — unified with the app language (settings.langue).
final selectedQuranLanguageProvider = Provider<String>(
  (ref) => ref.watch(settingsProvider).langue,
);

// ── Helpers ──────────────────────────────────────────────────────────────────

String translationText(Map<String, dynamic> verse, String lang) {
  final targetId = QuranTranslationId.forLanguage(lang);
  final translationValue = verse['translations'];
  final translations = translationValue is List
      ? translationValue
      : const <Object?>[];

  // Try to match by resource_id
  for (final t in translations) {
    if (t is! Map) continue;
    final map = t;
    if (map['resource_id'] == targetId) {
      final text = map['text'];
      return _stripHtml(text is String ? text : '');
    }
  }

  // Fallback: positional index — we always request TR(0), FR(1), EN(2)
  final index = lang == 'tr'
      ? 0
      : lang == 'fr'
      ? 1
      : 2;
  if (index < translations.length) {
    final translation = translations[index];
    if (translation is Map && translation['text'] is String) {
      return _stripHtml(translation['text'] as String);
    }
  }
  for (final translation in translations) {
    if (translation is Map && translation['text'] is String) {
      return _stripHtml(translation['text'] as String);
    }
  }
  return '';
}

String _stripHtml(String text) => text
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&apos;', "'")
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&nbsp;', ' ')
    .trim();

// ── Providers ─────────────────────────────────────────────────────────────────

final _quranConnectivityProvider = StreamProvider<List<ConnectivityResult>>(
  (_) => Connectivity().onConnectivityChanged,
);

final chaptersProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  ref.watch(_quranConnectivityProvider);
  final box = HiveService.quranCacheBox;
  final cached = box.get('chapters');
  if (cached != null) {
    final chapters = decodeQuranMapList(cached);
    if (chapters != null && isValidQuranChapters(chapters)) {
      final cachedAt = DateTime.tryParse(box.get('chapters_cached_at') ?? '');
      if (cachedAt == null ||
          DateTime.now().difference(cachedAt).inDays >= 30) {
        unawaited(_refreshChaptersSilently(ref));
      }
      return chapters;
    }
    await box.delete('chapters');
  }
  final chapters = await ref.read(quranApiServiceProvider).fetchChapters();
  if (!isValidQuranChapters(chapters)) {
    throw const ApiException(AppErrorCode.quranPayloadInvalid);
  }
  await box.put('chapters', jsonEncode(chapters));
  await box.put('chapters_cached_at', DateTime.now().toIso8601String());
  return chapters;
});

Future<void> _refreshChaptersSilently(Ref ref) async {
  try {
    final chapters = await ref.read(quranApiServiceProvider).fetchChapters();
    if (!isValidQuranChapters(chapters)) return;
    final box = HiveService.quranCacheBox;
    await box.put('chapters', jsonEncode(chapters));
    await box.put('chapters_cached_at', DateTime.now().toIso8601String());
  } catch (_) {
    // The valid local chapter list remains available.
  }
}

final surahVersesProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, int>((ref, chapterId) async {
      ref.watch(_quranConnectivityProvider);
      final expectedCount = _cachedVerseCount(chapterId);
      final cached = await HiveService.readQuranSurahCache(chapterId);
      if (cached != null) {
        final verses = decodeQuranMapList(cached);
        if (verses != null &&
            isValidQuranVerses(
              verses,
              chapterId,
              expectedCount: expectedCount,
            )) {
          return verses;
        }
        await HiveService.deleteQuranSurahCache(chapterId);
      }
      final verses = await ref
          .read(quranApiServiceProvider)
          .fetchVersesByChapter(chapterId);
      if (!isValidQuranVerses(
        verses,
        chapterId,
        expectedCount: expectedCount,
      )) {
        throw const ApiException(AppErrorCode.quranPayloadInvalid);
      }
      try {
        await HiveService.saveQuranSurahCache(chapterId, jsonEncode(verses));
      } catch (_) {
        // Valid network data remains readable for this session.
      }
      return verses;
    });

int? _cachedVerseCount(int chapterId) {
  final cached = HiveService.quranCacheBox.get('chapters');
  if (cached == null) return null;
  final chapters = decodeQuranMapList(cached);
  if (chapters == null || !isValidQuranChapters(chapters)) return null;
  for (final chapter in chapters) {
    if (chapter['id'] == chapterId) return chapter['verses_count'] as int;
  }
  return null;
}

final dailyVerseProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  ref.watch(_quranConnectivityProvider);
  final box = HiveService.quranCacheBox;
  final now = DateTime.now();
  final todayStr =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  Map<String, dynamic>? localFallback;
  final cached = box.get('daily_verse');
  if (cached != null) {
    final data = decodeQuranMap(cached);
    try {
      final verse = data == null
          ? null
          : Map<String, dynamic>.from(data['verse'] as Map);
      if (verse != null && isValidDailyVerse(verse)) {
        localFallback = verse;
        if (data?['date'] == todayStr) return verse;
      } else {
        await box.delete('daily_verse');
      }
    } catch (_) {
      await box.delete('daily_verse');
    }
  }

  try {
    final verse = await ref.read(quranApiServiceProvider).fetchRandomVerse();
    if (!isValidDailyVerse(verse)) return localFallback;
    await box.put(
      'daily_verse',
      jsonEncode({'date': todayStr, 'verse': verse}),
    );
    return verse;
  } catch (_) {
    return localFallback;
  }
});

final quranSearchProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, query) async {
      if (query.trim().isEmpty) return [];
      final trimmedQuery = query.trim();
      if (RegExp(r'^\d{1,3}:\d{1,3}$').hasMatch(trimmedQuery)) return [];

      final lang = ref.watch(selectedQuranLanguageProvider);
      final translationId = QuranTranslationId.forLanguage(lang);

      var cancelled = false;
      ref.onDispose(() => cancelled = true);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (cancelled) return [];
      try {
        return await ref
            .read(quranApiServiceProvider)
            .search(trimmedQuery, translationId);
      } catch (_) {
        return _searchCachedVerses(trimmedQuery, lang);
      }
    });

Future<List<Map<String, dynamic>>> _searchCachedVerses(
  String query,
  String lang,
) async {
  final normalizedQuery = query.toLowerCase();
  final results = <Map<String, dynamic>>[];
  final contentBox = HiveService.quranContentCacheBox;
  for (final key in contentBox.keys.whereType<String>()) {
    if (!RegExp(r'^surah_\d+_v3$').hasMatch(key)) continue;
    final raw = await contentBox.get(key);
    if (raw == null) continue;
    final verses = decodeQuranMapList(raw);
    if (verses == null) continue;
    for (final verse in verses) {
      final translation = translationText(verse, lang).toLowerCase();
      final arabicValue = verse['text_uthmani'];
      final arabic = arabicValue is String ? arabicValue : '';
      if (translation.contains(normalizedQuery) || arabic.contains(query)) {
        results.add(verse);
        if (results.length == 20) return results;
      }
    }
  }
  return results;
}

// ── Arabic font size ──────────────────────────────────────────────────────────

class _FontSizeNotifier extends StateNotifier<double> {
  _FontSizeNotifier() : super(_load());

  static double _load() {
    final v = HiveService.quranCacheBox.get('arabic_font_size');
    return v != null ? double.tryParse(v) ?? 24.0 : 24.0;
  }

  void increase() => _set((state + 2).clamp(16, 40));
  void decrease() => _set((state - 2).clamp(16, 40));

  void _set(double v) {
    state = v;
    unawaited(HiveService.quranCacheBox.put('arabic_font_size', v.toString()));
  }
}

final arabicFontSizeProvider = StateNotifierProvider<_FontSizeNotifier, double>(
  (ref) => _FontSizeNotifier(),
);

// ── Last read position ────────────────────────────────────────────────────────

class _LastReadNotifier extends StateNotifier<Map<String, dynamic>?> {
  _LastReadNotifier() : super(_load());

  static Map<String, dynamic>? _load() {
    final v = HiveService.quranCacheBox.get('last_read');
    if (v == null) return null;
    final decoded = decodeQuranMap(v);
    final normalized = decoded == null ? null : normalizeLastRead(decoded);
    if (normalized == null) {
      unawaited(HiveService.quranCacheBox.delete('last_read'));
      return null;
    }
    if (jsonEncode(decoded) != jsonEncode(normalized)) {
      unawaited(
        HiveService.quranCacheBox.put('last_read', jsonEncode(normalized)),
      );
    }
    return normalized;
  }

  void save({
    required int surahId,
    required String surahName,
    required int verseNumber,
  }) {
    if (surahId < 1 || surahId > 114 || verseNumber < 1) return;
    final data = {
      'surahId': surahId,
      'surahName': surahName,
      'verseNumber': verseNumber,
      'verseIndex': verseNumber - 1,
    };
    state = data;
    unawaited(HiveService.quranCacheBox.put('last_read', jsonEncode(data)));
  }

  void updateVerseNumber(int verseNumber) {
    if (state == null) return;
    if (verseNumber < 1) return;
    final updated = {
      ...state!,
      'verseNumber': verseNumber,
      'verseIndex': verseNumber - 1,
    };
    state = updated;
    unawaited(HiveService.quranCacheBox.put('last_read', jsonEncode(updated)));
  }
}

final lastReadProvider =
    StateNotifierProvider<_LastReadNotifier, Map<String, dynamic>?>(
      (ref) => _LastReadNotifier(),
    );

// ── Favorites ─────────────────────────────────────────────────────────────────

class _FavoritesNotifier extends StateNotifier<List<Map<String, dynamic>>> {
  _FavoritesNotifier() : super(_load());

  static List<Map<String, dynamic>> _load() {
    final v = HiveService.quranCacheBox.get('favorites');
    if (v == null) return [];
    try {
      final decoded = jsonDecode(v);
      final normalized = normalizeQuranFavorites(decoded);
      if (jsonEncode(decoded) != jsonEncode(normalized)) {
        unawaited(
          HiveService.quranCacheBox.put('favorites', jsonEncode(normalized)),
        );
      }
      return normalized;
    } catch (_) {
      unawaited(HiveService.quranCacheBox.delete('favorites'));
      return [];
    }
  }

  bool isFavorite(String verseKey) =>
      state.any((f) => f['verseKey'] == verseKey);

  void toggle(Map<String, dynamic> favorite) {
    final key = favorite['verseKey'] as String;
    if (isFavorite(key)) {
      state = state.where((f) => f['verseKey'] != key).toList();
    } else {
      state = [...state, favorite];
    }
    unawaited(HiveService.quranCacheBox.put('favorites', jsonEncode(state)));
  }

  void remove(String verseKey) {
    state = state.where((f) => f['verseKey'] != verseKey).toList();
    unawaited(HiveService.quranCacheBox.put('favorites', jsonEncode(state)));
  }
}

final favoritesProvider =
    StateNotifierProvider<_FavoritesNotifier, List<Map<String, dynamic>>>(
      (ref) => _FavoritesNotifier(),
    );

// ── Audio ─────────────────────────────────────────────────────────────────────

// ── Reciter selection ─────────────────────────────────────────────────────────

class _ReciterNotifier extends StateNotifier<int> {
  _ReciterNotifier() : super(_load());

  static int _load() {
    final v = HiveService.quranCacheBox.get('selected_reciter');
    return v != null ? int.tryParse(v) ?? 7 : 7;
  }

  void select(int id) {
    state = id;
    unawaited(HiveService.quranCacheBox.put('selected_reciter', id.toString()));
  }
}

final selectedReciterProvider = StateNotifierProvider<_ReciterNotifier, int>(
  (ref) => _ReciterNotifier(),
);

final recitersProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) async {
    return ref.read(quranApiServiceProvider).fetchReciters();
  },
);

// chapterAudioProvider prend (chapterId, reciterId) pour gérer plusieurs récitateurs
final chapterAudioProvider = FutureProvider.autoDispose
    .family<Map<String, String>, (int, int)>((ref, params) async {
      final (chapterId, reciterId) = params;
      return ref
          .read(quranApiServiceProvider)
          .fetchChapterAudio(chapterId, recitationId: reciterId);
    });

class AudioState {
  final String? currentVerseKey;
  final int? chapterId;
  final int reciterId;
  final String surahName;
  final bool isPlaying;
  final bool isLoading;
  final List<String> verseOrder;
  final Map<String, String> urls;

  const AudioState({
    this.currentVerseKey,
    this.chapterId,
    this.reciterId = 7,
    this.surahName = '',
    this.isPlaying = false,
    this.isLoading = false,
    this.verseOrder = const [],
    this.urls = const {},
  });

  bool get isActive => currentVerseKey != null;

  AudioState copyWith({
    String? currentVerseKey,
    int? chapterId,
    int? reciterId,
    String? surahName,
    bool? isPlaying,
    bool? isLoading,
    List<String>? verseOrder,
    Map<String, String>? urls,
    bool clearVerseKey = false,
  }) {
    return AudioState(
      currentVerseKey: clearVerseKey
          ? null
          : (currentVerseKey ?? this.currentVerseKey),
      chapterId: chapterId ?? this.chapterId,
      reciterId: reciterId ?? this.reciterId,
      surahName: surahName ?? this.surahName,
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      verseOrder: verseOrder ?? this.verseOrder,
      urls: urls ?? this.urls,
    );
  }
}

class AudioNotifier extends StateNotifier<AudioState> {
  final QuranApiService _api;
  final QuranAudioHandler _handler;
  late final StreamSubscription<PlayerState> _playerStateSubscription;
  late final StreamSubscription<PlaybackEvent> _playbackEventSubscription;
  bool _isBusy = false;

  AudioNotifier(this._api, this._handler) : super(const AudioState()) {
    _activateHandlerControls();

    _playerStateSubscription = _handler.playerStateStream.listen((ps) {
      if (!mounted) return;
      // Advance only on natural completion, never while loading a new source.
      if (state.isActive &&
          ps.processingState == ProcessingState.completed &&
          !_isBusy) {
        unawaited(_advance());
      }
      state = state.copyWith(
        isPlaying: ps.playing,
        isLoading:
            ps.processingState == ProcessingState.loading ||
            ps.processingState == ProcessingState.buffering,
      );
    });
    // On error: stop cleanly so the user can tap again — don't auto-skip.
    _playbackEventSubscription = _handler.playbackEventStream.listen(
      (_) {},
      onError: (Object e, StackTrace _) {
        _isBusy = false;
        if (mounted) state = state.copyWith(isLoading: false, isPlaying: false);
      },
    );
  }

  Future<void> playChapter({
    required String startVerseKey,
    required int chapterId,
    required int reciterId,
    required String surahName,
    required Map<String, String> urls,
    required List<String> verseOrder,
  }) async {
    if (_isBusy) return;
    await _playVerse(
      verseKey: startVerseKey,
      chapterId: chapterId,
      reciterId: reciterId,
      surahName: surahName,
      urls: urls,
      verseOrder: verseOrder,
    );
  }

  Future<void> _playVerse({
    required String verseKey,
    required int chapterId,
    required int reciterId,
    required String surahName,
    required Map<String, String> urls,
    required List<String> verseOrder,
  }) async {
    if (_isBusy) return;
    _isBusy = true;
    _activateHandlerControls();

    state = state.copyWith(
      currentVerseKey: verseKey,
      chapterId: chapterId,
      reciterId: reciterId,
      surahName: surahName,
      urls: urls,
      verseOrder: verseOrder,
      isLoading: true,
      isPlaying: false,
    );

    final url = urls[verseKey];
    if (url == null) {
      _isBusy = false;
      if (mounted) unawaited(_advance());
      return;
    }

    try {
      await _handler.loadAndPlayVerse(
        url: url,
        verseKey: verseKey,
        chapterId: chapterId,
        surahName: surahName,
      );
      if (!mounted) {
        _isBusy = false;
        return;
      }
      state = state.copyWith(isLoading: false, isPlaying: true);
      _isBusy = false;
    } catch (_) {
      _isBusy = false;
      if (mounted) state = state.copyWith(isLoading: false, isPlaying: false);
    }
  }

  Future<void> togglePause() async {
    state.isPlaying ? await _handler.pause() : await _handler.play();
  }

  Future<void> seek(Duration position) => _handler.seek(position);

  Future<void> playPrevious() async {
    if (_isBusy) return;
    final order = state.verseOrder;
    final idx = order.indexOf(state.currentVerseKey ?? '');
    if (idx <= 0) return;
    await _playVerse(
      verseKey: order[idx - 1],
      chapterId: state.chapterId ?? _chapterIdFromKey(order[idx - 1]),
      reciterId: state.reciterId,
      surahName: state.surahName,
      urls: state.urls,
      verseOrder: order,
    );
  }

  Future<void> playNext() async {
    if (_isBusy) return;
    await _advance();
  }

  Future<void> stop() async {
    if (!state.isActive) return;
    _isBusy = false;
    await _handler.stop();
  }

  Future<void> _advance() async {
    if (_isBusy) return;
    final order = state.verseOrder;
    final idx = order.indexOf(state.currentVerseKey ?? '');
    if (idx >= 0 && idx < order.length - 1) {
      await _playVerse(
        verseKey: order[idx + 1],
        chapterId: state.chapterId ?? _chapterIdFromKey(order[idx + 1]),
        reciterId: state.reciterId,
        surahName: state.surahName,
        urls: state.urls,
        verseOrder: order,
      );
      return;
    }

    final currentChapter =
        state.chapterId ?? _chapterIdFromKey(state.currentVerseKey ?? '114:1');
    if (currentChapter >= 114) {
      await stop();
      return;
    }

    // Load only the next surah. This keeps the verse/text synchronisation and
    // avoids holding the complete 6,236-item Quran queue in memory.
    _isBusy = true;
    state = state.copyWith(isLoading: true, isPlaying: false);
    try {
      final nextChapter = currentChapter + 1;
      final urls = await _api.fetchChapterAudio(
        nextChapter,
        recitationId: state.reciterId,
      );
      final verseOrder = _orderedVerseKeys(urls);
      if (verseOrder.isEmpty) throw StateError('No audio for chapter');
      _isBusy = false;
      if (!mounted) return;
      await _playVerse(
        verseKey: verseOrder.first,
        chapterId: nextChapter,
        reciterId: state.reciterId,
        surahName: _cachedSurahName(nextChapter),
        urls: urls,
        verseOrder: verseOrder,
      );
    } catch (_) {
      _isBusy = false;
      if (mounted) {
        state = state.copyWith(isLoading: false, isPlaying: false);
      }
    }
  }

  void _clearState() {
    if (mounted) state = const AudioState();
  }

  void _activateHandlerControls() {
    _handler.setControlCallbacks(
      onNext: playNext,
      onPrevious: playPrevious,
      onStop: _clearState,
    );
  }

  @override
  void dispose() {
    _handler.onSkipToNextRequested = null;
    _handler.onSkipToPreviousRequested = null;
    _handler.onStopRequested = null;
    unawaited(_playerStateSubscription.cancel());
    unawaited(_playbackEventSubscription.cancel());
    super.dispose();
  }
}

final audioProvider = StateNotifierProvider<AudioNotifier, AudioState>(
  (ref) => AudioNotifier(ref.read(quranApiServiceProvider), quranAudioHandler),
);

// Kept separate from AudioState so high-frequency progress updates rebuild
// only the compact player, not every visible verse audio button.
final audioPositionProvider = StreamProvider.autoDispose<Duration>(
  (ref) => quranAudioHandler.positionStream,
);

final audioDurationProvider = StreamProvider.autoDispose<Duration?>(
  (ref) => quranAudioHandler.durationStream,
);

int _chapterIdFromKey(String verseKey) =>
    int.tryParse(verseKey.split(':').first) ?? 1;

List<String> _orderedVerseKeys(Map<String, String> urls) {
  final keys = urls.keys.toList();
  keys.sort((a, b) {
    final aParts = a.split(':');
    final bParts = b.split(':');
    final chapterComparison = (int.tryParse(aParts.first) ?? 0).compareTo(
      int.tryParse(bParts.first) ?? 0,
    );
    if (chapterComparison != 0) return chapterComparison;
    return (int.tryParse(aParts.last) ?? 0).compareTo(
      int.tryParse(bParts.last) ?? 0,
    );
  });
  return keys;
}

String _cachedSurahName(int chapterId) {
  final cached = HiveService.quranCacheBox.get('chapters');
  if (cached != null) {
    final chapters = decodeQuranMapList(cached);
    if (chapters != null) {
      for (final chapter in chapters) {
        if (chapter['id'] == chapterId) {
          return chapter['name_simple'] as String? ?? 'Surah $chapterId';
        }
      }
    }
  }
  return 'Surah $chapterId';
}
