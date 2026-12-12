import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/time/clock.dart';
import '../../settings/application/settings_notifier.dart';
import '../data/hadith_repository.dart';
import '../domain/hadith.dart';
import '../domain/hadith_rules.dart';

/// Language of the hadith texts: the app language (INV-05).
final hadithLanguageProvider = Provider<String>(
  (ref) => ref.watch(settingsProvider).language.name,
);

/// Family key of an edition: language and collection.
typedef HadithEditionKey = ({String lang, String collection});

/// An edition ready to browse: its search index is built once, so typing
/// only scans pre-folded texts.
class HadithEditionView {
  HadithEditionView(this.edition, {required this.usedFallback})
    : index = HadithSearchIndex(edition.hadiths);

  final HadithEdition edition;
  final bool usedFallback;
  final HadithSearchIndex index;
}

/// One edition (TRD HadithEditionNotifier). Released when no screen shows
/// it, so at most the edition being read stays in memory (DEF-16).
class HadithEditionNotifier
    extends
        AutoDisposeFamilyAsyncNotifier<HadithEditionView, HadithEditionKey> {
  @override
  Future<HadithEditionView> build(HadithEditionKey key) async {
    final result = await ref
        .watch(hadithRepositoryProvider)
        .edition(
          key.lang,
          key.collection,
          // Looked up per call: the progress state only lives while shown.
          onProgress: (received, total) => ref
              .read(hadithDownloadProgressProvider(key).notifier)
              .report(received, total),
        );
    return HadithEditionView(result.edition, usedFallback: result.usedFallback);
  }

  /// Pull-to-refresh: the shown edition stays while the new one downloads,
  /// and also when the download fails — the error is then returned.
  Future<Object?> refresh() async {
    final key = arg;
    try {
      final result = await ref
          .read(hadithRepositoryProvider)
          .refresh(key.lang, key.collection);
      state = AsyncData(
        HadithEditionView(result.edition, usedFallback: result.usedFallback),
      );
      return null;
    } on Object catch (error) {
      return error;
    }
  }
}

final hadithEditionProvider = AsyncNotifierProvider.autoDispose
    .family<HadithEditionNotifier, HadithEditionView, HadithEditionKey>(
      HadithEditionNotifier.new,
    );

/// A running edition download (ADR 0008): [fraction] received, `null`
/// while the size is unknown.
typedef HadithDownloadStatus = ({double? fraction});

/// Progress of an edition download, `null` until the first bytes arrive.
/// Watched only by the loading state, so a retry starts from scratch.
class HadithDownloadProgressNotifier
    extends AutoDisposeFamilyNotifier<HadithDownloadStatus?, HadithEditionKey> {
  @override
  HadithDownloadStatus? build(HadithEditionKey key) => null;

  void report(int received, int total) {
    final HadithDownloadStatus next = (
      fraction: downloadFraction(received, total),
    );
    if (next != state) state = next;
  }
}

final hadithDownloadProgressProvider = NotifierProvider.autoDispose
    .family<
      HadithDownloadProgressNotifier,
      HadithDownloadStatus?,
      HadithEditionKey
    >(HadithDownloadProgressNotifier.new);

/// The hadith of the day and where it comes from (PRD §5.9).
typedef DailyHadith = ({Hadith hadith, String collectionName});

/// Hadith of the day of the Hub: Bukhari in the app language (English when
/// missing), picked by [dailyHadith] for the clock's date.
final dailyHadithProvider = FutureProvider.autoDispose<DailyHadith?>((
  ref,
) async {
  final lang = ref.watch(hadithLanguageProvider);
  final result = await ref
      .watch(hadithRepositoryProvider)
      .edition(lang, defaultHadithCollection);
  final hadith = dailyHadith(result.edition.hadiths, ref.read(clockProvider)());
  if (hadith == null) return null;
  return (hadith: hadith, collectionName: result.edition.collectionName);
});
