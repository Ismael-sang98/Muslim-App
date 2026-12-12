import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/settings_notifier.dart';
import '../data/quran_repository.dart';
import '../domain/surah.dart';
import '../domain/verse.dart';

/// Language of the Quran translations: the app language (INV-05).
final selectedQuranLanguageProvider = Provider<String>(
  (ref) => ref.watch(settingsProvider).language.name,
);

/// Network changes, so a failed load retries once the device is back online.
final quranConnectivityProvider = StreamProvider<List<ConnectivityResult>>(
  (_) => Connectivity().onConnectivityChanged,
);

/// The 114 surahs (cache first, PRD M9.1).
final chaptersProvider = FutureProvider<List<Surah>>((ref) {
  ref.watch(quranConnectivityProvider);
  return ref.watch(quranRepositoryProvider).chapters();
});

/// One surah by id, `null` when unknown.
final surahProvider = FutureProvider.family<Surah?, int>((ref, surahId) async {
  final surahs = await ref.watch(chaptersProvider.future);
  for (final surah in surahs) {
    if (surah.id == surahId) return surah;
  }
  return null;
});

/// Verses of a surah, validated against its verse count when known.
final surahVersesProvider = FutureProvider.autoDispose.family<List<Verse>, int>(
  (ref, surahId) {
    ref.watch(quranConnectivityProvider);
    final surahs = ref.read(chaptersProvider).valueOrNull;
    int? expectedCount;
    for (final surah in surahs ?? const <Surah>[]) {
      if (surah.id == surahId) expectedCount = surah.versesCount;
    }
    return ref
        .watch(quranRepositoryProvider)
        .surahVerses(surahId, expectedCount: expectedCount);
  },
);
