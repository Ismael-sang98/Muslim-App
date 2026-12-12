import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_env.dart';
import '../config/quran_translation_id.dart';
import 'app_exception.dart';
import 'dio_factory.dart';
import 'quran_audio_url.dart';

class QuranApiService {
  static const String _baseUrl = 'https://api.quran.com/api/v4';

  final Dio _dio;

  QuranApiService([Dio? dio])
    : _dio =
          dio ??
          DioFactory.create(
            baseUrl: _baseUrl,
            headers: {'X-Auth-Token': AppEnv.quranApiKey},
            interceptors: const [_QuranKeyGuard()],
          );

  Future<List<Map<String, dynamic>>> fetchChapters() async {
    return _request(() async {
      final response = await _dio.get<Object?>('/chapters');
      return _maps(_json(response.data)['chapters']);
    });
  }

  Future<List<Map<String, dynamic>>> fetchVersesByChapter(int chapterId) async {
    return _request(() async {
      final response = await _dio.get<Object?>(
        '/verses/by_chapter/$chapterId',
        queryParameters: {
          'translations': QuranTranslationId.all,
          'fields': 'text_uthmani,verse_key',
          'per_page': 300,
        },
      );
      return _maps(_json(response.data)['verses']);
    });
  }

  Future<Map<String, dynamic>> fetchRandomVerse() async {
    return _request(() async {
      final response = await _dio.get<Object?>(
        '/verses/random',
        queryParameters: {
          'translations': QuranTranslationId.all,
          'fields': 'text_uthmani,verse_key',
        },
      );
      return _json(_json(response.data)['verse']);
    });
  }

  Future<List<Map<String, dynamic>>> fetchChapterReciters({
    String language = 'en',
  }) async {
    return _request(() async {
      try {
        final response = await _dio.get<Object?>(
          '/resources/chapter_reciters',
          queryParameters: {'language': language},
        );
        return _maps(_json(response.data)['reciters'] ?? const <Object?>[]);
      } on DioException {
        // The legacy api.quran.com resource endpoint can return an HTML 503
        // while its compatible qari catalogue and chapter files remain online.
        final response = await _dio.get<Object?>('/audio/qaris');
        final data = response.data;
        if (data is! List) throw const FormatException();
        return data
            .whereType<Map<Object?, Object?>>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    });
  }

  Future<List<Map<String, dynamic>>> fetchChapterAudioFiles(
    int chapterReciterId,
  ) async {
    return _request(() async {
      final response = await _dio.get<Object?>(
        '/chapter_recitations/$chapterReciterId',
      );
      return _maps(_json(response.data)['audio_files'] ?? const <Object?>[]);
    });
  }

  Future<List<Map<String, dynamic>>> fetchReciters() async {
    return _request(() async {
      final response = await _dio.get<Object?>('/resources/recitations');
      return _maps(_json(response.data)['recitations'] ?? const <Object?>[]);
    });
  }

  Future<Map<String, String>> fetchChapterAudio(
    int chapterId, {
    int recitationId = 7,
  }) async {
    return _request(() async {
      final response = await _dio.get<Object?>(
        '/recitations/$recitationId/by_chapter/$chapterId',
        queryParameters: {'per_page': 300},
      );
      final files = _maps(
        _json(response.data)['audio_files'] ?? const <Object?>[],
      );
      return {
        for (final f in files)
          if (f['verse_key'] is String && verseAudioUrl(f['url']) != null)
            f['verse_key'] as String: verseAudioUrl(f['url'])!,
      };
    });
  }

  Future<List<Map<String, dynamic>>> search(
    String query,
    int translationId,
  ) async {
    return _request(() async {
      final response = await _dio.get<Object?>(
        '/search',
        queryParameters: {
          'q': query,
          'size': 20,
          'translations': translationId,
        },
      );
      final search = _json(response.data)['search'];
      final results = search == null ? null : _json(search)['results'];
      return _maps(results ?? const <Object?>[]);
    });
  }

  /// Decodes a JSON object; any other shape is a format error.
  static Map<String, dynamic> _json(Object? raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    throw const FormatException('Unexpected quran.com payload');
  }

  /// Decodes a JSON array of objects.
  static List<Map<String, dynamic>> _maps(Object? raw) {
    if (raw is! List) throw const FormatException('Unexpected quran.com list');
    return raw.map(_json).toList();
  }

  /// Runs [body], translating Dio and payload errors into [AppException]
  /// (docs/02_TRD_SPECIFICATION_TECHNIQUE.md §3.2).
  static Future<T> _request<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on DioException catch (e) {
      throw mapDioError(e, source: ApiSource.quran);
    } on FormatException catch (e) {
      throw ApiException(AppErrorCode.quranPayloadInvalid, cause: e);
    } on TypeError catch (e) {
      throw ApiException(AppErrorCode.quranPayloadInvalid, cause: e);
    }
  }
}

/// Rejects every quran.com request before it reaches the network when the
/// build has no API key (QURAN_KEY_MISSING, DEF-22).
class _QuranKeyGuard extends Interceptor {
  const _QuranKeyGuard();

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (AppEnv.hasQuranApiKey) {
      handler.next(options);
      return;
    }
    handler.reject(
      DioException(
        requestOptions: options,
        error: const ApiException(AppErrorCode.quranKeyMissing),
      ),
    );
  }
}

final quranApiServiceProvider = Provider<QuranApiService>(
  (ref) => QuranApiService(),
);
