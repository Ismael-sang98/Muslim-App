import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_env.dart';
import '../config/quran_translation_id.dart';
import 'api_exceptions.dart';

class QuranApiService {
  static const String _baseUrl = 'https://api.quran.com/api/v4';

  final Dio _dio;

  QuranApiService()
    : _dio = Dio(
        BaseOptions(
          baseUrl: _baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          headers: {'X-Auth-Token': AppEnv.quranApiKey},
        ),
      )..interceptors.add(const _QuranKeyGuard());

  Future<List<Map<String, dynamic>>> fetchChapters() async {
    try {
      final response = await _dio.get<Object?>('/chapters');
      return _maps(_json(response.data)['chapters']);
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<List<Map<String, dynamic>>> fetchVersesByChapter(int chapterId) async {
    try {
      final response = await _dio.get<Object?>(
        '/verses/by_chapter/$chapterId',
        queryParameters: {
          'translations': QuranTranslationId.all,
          'fields': 'text_uthmani,verse_key',
          'per_page': 300,
        },
      );
      return _maps(_json(response.data)['verses']);
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<Map<String, dynamic>> fetchRandomVerse() async {
    try {
      final response = await _dio.get<Object?>(
        '/verses/random',
        queryParameters: {
          'translations': QuranTranslationId.all,
          'fields': 'text_uthmani,verse_key',
        },
      );
      return _json(_json(response.data)['verse']);
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<List<Map<String, dynamic>>> fetchChapterReciters({
    String language = 'en',
  }) async {
    try {
      final response = await _dio.get<Object?>(
        '/resources/chapter_reciters',
        queryParameters: {'language': language},
      );
      return _maps(_json(response.data)['reciters'] ?? const <Object?>[]);
    } on DioException {
      // The legacy api.quran.com resource endpoint can return an HTML 503
      // while its compatible qari catalogue and chapter files remain online.
      try {
        final response = await _dio.get<Object?>('/audio/qaris');
        final data = response.data;
        if (data is! List) throw const FormatException();
        return data
            .whereType<Map<Object?, Object?>>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } on DioException catch (fallbackError) {
        _handleDioError(fallbackError);
      }
    }
  }

  Future<List<Map<String, dynamic>>> fetchChapterAudioFiles(
    int chapterReciterId,
  ) async {
    try {
      final response = await _dio.get<Object?>(
        '/chapter_recitations/$chapterReciterId',
      );
      return _maps(_json(response.data)['audio_files'] ?? const <Object?>[]);
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<List<Map<String, dynamic>>> fetchReciters() async {
    try {
      final response = await _dio.get<Object?>('/resources/recitations');
      return _maps(_json(response.data)['recitations'] ?? const <Object?>[]);
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<Map<String, String>> fetchChapterAudio(
    int chapterId, {
    int recitationId = 7,
  }) async {
    try {
      const cdnBase = 'https://verses.quran.com/';
      final response = await _dio.get<Object?>(
        '/recitations/$recitationId/by_chapter/$chapterId',
        queryParameters: {'per_page': 300},
      );
      final files = _maps(
        _json(response.data)['audio_files'] ?? const <Object?>[],
      );
      return {
        for (final f in files)
          f['verse_key'] as String: '$cdnBase${f['url'] as String}',
      };
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<List<Map<String, dynamic>>> search(
    String query,
    int translationId,
  ) async {
    try {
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
    } on DioException catch (e) {
      _handleDioError(e);
    }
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

  Never _handleDioError(DioException e) {
    if (e.error is QuranKeyMissingException) {
      throw const QuranKeyMissingException();
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        throw const ApiTimeoutException();
      case DioExceptionType.connectionError:
        throw const NetworkException();
      case DioExceptionType.badResponse:
        throw ServerException(e.response?.statusCode ?? 500);
      default:
        throw NetworkException(e.message ?? 'Erreur réseau');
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
        error: const QuranKeyMissingException(),
      ),
    );
  }
}

final quranApiServiceProvider = Provider<QuranApiService>(
  (ref) => QuranApiService(),
);
