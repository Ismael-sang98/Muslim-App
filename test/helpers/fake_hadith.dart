import 'dart:async';

import 'package:namaz_vakti/core/api/app_exception.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_api.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_cache_store.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_user_data_repository.dart';
import 'package:namaz_vakti/features/hadith/domain/hadith.dart';

/// CDN payload of an edition named [name] with [texts] numbered from 1.
Map<String, Object?> hadithPayload(
  String name,
  List<String> texts, {
  Map<String, Object?>? metadata,
}) => {
  'metadata': {'name': name, ...?metadata},
  'hadiths': [
    for (var i = 0; i < texts.length; i++)
      {'hadithnumber': i + 1, 'text': texts[i]},
  ],
};

/// [HadithCacheStore] in memory, counting reads.
class InMemoryHadithCacheStore implements HadithCacheStore {
  final Map<String, String> values = {};
  final List<String> reads = [];

  @override
  Future<String?> read(String edition) async {
    reads.add(edition);
    return values[edition];
  }

  @override
  Future<void> write(String edition, String payload) async =>
      values[edition] = payload;

  @override
  Future<void> delete(String edition) async => values.remove(edition);
}

/// [HadithApi] serving [payloads] by edition id; others fail offline.
class FakeHadithApi implements HadithApi {
  FakeHadithApi([Map<String, Object?>? payloads]) : payloads = payloads ?? {};

  final Map<String, Object?> payloads;
  final List<String> fetched = [];

  /// When set, every fetch throws it.
  AppException? failure;

  /// Reported to `onProgress`, as (received, total), before answering.
  List<(int, int)> progress = const [];

  /// When set, fetches wait for it after reporting [progress].
  Completer<void>? gate;

  @override
  Future<Object?> fetchEdition(
    String edition, {
    DownloadProgress? onProgress,
  }) async {
    fetched.add(edition);
    for (final (received, total) in progress) {
      onProgress?.call(received, total);
    }
    await gate?.future;
    final error = failure;
    if (error != null) throw error;
    if (!payloads.containsKey(edition)) {
      throw const ApiException(AppErrorCode.netOffline);
    }
    return payloads[edition];
  }
}

/// [HadithUserDataRepository] in memory.
class InMemoryHadithUserData implements HadithUserDataRepository {
  final Map<String, HadithFavorite> saved = {};
  final Map<String, int> read = {};

  @override
  List<HadithFavorite> favorites() => saved.values.toList()
    ..sort(
      (a, b) => a.edition == b.edition
          ? a.number.compareTo(b.number)
          : a.edition.compareTo(b.edition),
    );

  @override
  bool isFavorite(String edition, int number) =>
      saved.containsKey(HadithFavorite.keyFor(edition, number));

  @override
  Future<void> toggle(HadithFavorite favorite) async {
    if (saved.remove(favorite.key) == null) saved[favorite.key] = favorite;
  }

  @override
  int? progress(String collection) => read[collection];

  @override
  Future<void> saveProgress(String collection, int number) async =>
      read[collection] = number;
}
