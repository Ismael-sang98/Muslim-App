import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/log/app_log.dart';
import '../domain/hadith.dart';
import '../domain/hadith_rules.dart';
import 'hadith_api.dart';
import 'hadith_cache_store.dart';
import 'hadith_codec.dart';

/// An edition as shown: in the language asked for, or English with
/// [usedFallback] (PRD M12.1).
typedef HadithEditionResult = ({HadithEdition edition, bool usedFallback});

/// Hadith editions (TRD HadithRepository): cache first, then the CDN; the
/// fresh payload is cached once decoded. A corrupted cache entry is deleted
/// and refetched.
class HadithRepository {
  HadithRepository(this._api, this._store);

  static const String _logName = 'Hadith';

  final HadithApi _api;
  final HadithCacheStore _store;

  /// Throws [AppException]s only; an unknown collection is
  /// `HADITH_PARSE_ERROR`. [onProgress] follows a download, not a cache read.
  Future<HadithEditionResult> edition(
    String lang,
    String collection, {
    DownloadProgress? onProgress,
  }) async {
    final resolved = _resolve(lang, collection);
    final cached = await _cached(resolved.id);
    if (cached != null) {
      return (edition: cached, usedFallback: resolved.usedFallback);
    }
    return _download(resolved.id, resolved.usedFallback, onProgress);
  }

  /// Pull-to-refresh: downloads again; the cached payload is replaced only
  /// once the new one is decoded, so a failed refresh keeps it.
  Future<HadithEditionResult> refresh(String lang, String collection) {
    final resolved = _resolve(lang, collection);
    return _download(resolved.id, resolved.usedFallback);
  }

  ({String id, bool usedFallback}) _resolve(String lang, String collection) {
    final resolved = resolveEdition(lang, collection);
    if (resolved == null) {
      throw const ApiException(AppErrorCode.hadithParseError);
    }
    return resolved;
  }

  Future<HadithEdition?> _cached(String id) async {
    final raw = await _store.read(id);
    if (raw == null) return null;
    try {
      return await compute(_decodePayload, (id, raw));
    } on Object catch (e) {
      AppLog.w(
        'Corrupted cache entry: $id',
        name: _logName,
        code: AppErrorCode.hadithParseError,
        error: e,
      );
      await _store.delete(id);
      return null;
    }
  }

  Future<HadithEditionResult> _download(
    String id,
    bool usedFallback, [
    DownloadProgress? onProgress,
  ]) async {
    final json = await _api.fetchEdition(id, onProgress: onProgress);
    final HadithEdition edition;
    try {
      edition = HadithCodec.decode(id, json);
    } on Object catch (e) {
      AppLog.w(
        'Malformed edition: $id',
        name: _logName,
        code: AppErrorCode.hadithParseError,
        error: e,
      );
      throw ApiException(AppErrorCode.hadithParseError, cause: e);
    }
    await _store.write(id, jsonEncode(HadithCodec.encode(edition)));
    AppLog.d('Fetched $id (${edition.hadiths.length} hadiths)', name: _logName);
    return (edition: edition, usedFallback: usedFallback);
  }
}

/// Isolate entry point: an edition payload is several megabytes.
HadithEdition _decodePayload((String, String) input) =>
    HadithCodec.decode(input.$1, jsonDecode(input.$2));

final hadithRepositoryProvider = Provider<HadithRepository>(
  (ref) => HadithRepository(
    ref.watch(hadithApiProvider),
    ref.watch(hadithCacheStoreProvider),
  ),
);
