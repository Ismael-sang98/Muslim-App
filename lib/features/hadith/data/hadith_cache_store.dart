import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/hive/hive_service.dart';

/// Edition payloads of `hadith_cache`, a `LazyBox<String>` keyed by edition
/// id: only the edition being read is loaded into memory (DEF-16).
abstract interface class HadithCacheStore {
  Future<String?> read(String edition);

  Future<void> write(String edition, String payload);

  Future<void> delete(String edition);
}

class HiveHadithCacheStore implements HadithCacheStore {
  const HiveHadithCacheStore();

  @override
  Future<String?> read(String edition) =>
      HiveService.hadithCacheBox.get(edition);

  @override
  Future<void> write(String edition, String payload) =>
      HiveService.hadithCacheBox.put(edition, payload);

  @override
  Future<void> delete(String edition) =>
      HiveService.hadithCacheBox.delete(edition);
}

final hadithCacheStoreProvider = Provider<HadithCacheStore>(
  (_) => const HiveHadithCacheStore(),
);
