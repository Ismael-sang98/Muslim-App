import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/quran_repository.dart';
import '../domain/reading_rules.dart';
import '../domain/verse.dart';
import 'quran_providers.dart';

/// Text typed in the Quran search field (PRD M9.3).
class QuranSearchNotifier extends AutoDisposeNotifier<String> {
  @override
  String build() => '';

  void update(String query) => state = query;

  void clear() => state = '';
}

final quranSearchQueryProvider =
    NotifierProvider.autoDispose<QuranSearchNotifier, String>(
      QuranSearchNotifier.new,
    );

/// Debounce before the `/search` request (PRD M9.3).
const Duration quranSearchDebounce = Duration(milliseconds: 350);

/// Verses matching a query: none for a `S:V` reference or a query shorter
/// than 2 characters; the request waits [quranSearchDebounce] and is
/// dropped if the query changes meanwhile.
final quranVerseSearchProvider = FutureProvider.autoDispose
    .family<List<Verse>, String>((ref, query) async {
      final trimmed = query.trim();
      if (!isQuranSearchActive(trimmed) ||
          parseVerseReference(trimmed) != null) {
        return const [];
      }
      final lang = ref.watch(selectedQuranLanguageProvider);
      var cancelled = false;
      ref.onDispose(() => cancelled = true);
      await Future<void>.delayed(quranSearchDebounce);
      if (cancelled) return const [];
      return ref.read(quranRepositoryProvider).search(trimmed, lang);
    });
