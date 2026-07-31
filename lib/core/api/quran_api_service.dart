import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/quran_config.dart';
import 'api_exceptions.dart';

class QuranApiService {
  final Dio _dio;

  QuranApiService()
    : _dio = Dio(
        BaseOptions(
          baseUrl: QuranConfig.baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          headers: {'X-Auth-Token': QuranConfig.apiKey},
        ),
      );

  Future<List<Map<String, dynamic>>> fetchChapters() async {
    try {
      final response = await _dio.get('/chapters');
      final data = response.data as Map<String, dynamic>;
      return (data['chapters'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<List<Map<String, dynamic>>> fetchVersesByChapter(int chapterId) async {
    try {
      final response = await _dio.get(
        '/verses/by_chapter/$chapterId',
        queryParameters: {
          'translations':
              '${QuranConfig.trId},${QuranConfig.frId},${QuranConfig.enId}',
          'fields': 'text_uthmani,verse_key',
          'per_page': 300,
        },
      );
      final data = response.data as Map<String, dynamic>;
      return (data['verses'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<Map<String, dynamic>> fetchRandomVerse() async {
    try {
      final response = await _dio.get(
        '/verses/random',
        queryParameters: {
          'translations':
              '${QuranConfig.trId},${QuranConfig.frId},${QuranConfig.enId}',
          'fields': 'text_uthmani,verse_key',
        },
      );
      final data = response.data as Map<String, dynamic>;
      return Map<String, dynamic>.from(data['verse'] as Map);
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<List<Map<String, dynamic>>> fetchChapterReciters({
    String language = 'en',
  }) async {
    try {
      final response = await _dio.get(
        '/resources/chapter_reciters',
        queryParameters: {'language': language},
      );
      return (response.data['reciters'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } on DioException {
      // The legacy api.quran.com resource endpoint can return an HTML 503
      // while its compatible qari catalogue and chapter files remain online.
      try {
        final response = await _dio.get('/audio/qaris');
        final data = response.data;
        if (data is! List) throw const FormatException();
        return data
            .whereType<Map>()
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
      final response = await _dio.get('/chapter_recitations/$chapterReciterId');
      return (response.data['audio_files'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<String?> fetchSurahAudioUrl(
    int chapterId, {
    required int chapterReciterId,
  }) async {
    try {
      final response = await _dio.get(
        '/chapter_recitations/$chapterReciterId/$chapterId',
      );
      final audioFile = response.data['audio_file'] as Map?;
      return audioFile?['audio_url'] as String?;
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<List<Map<String, dynamic>>> fetchReciters() async {
    try {
      final response = await _dio.get('/resources/recitations');
      return (response.data['recitations'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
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
      final response = await _dio.get(
        '/recitations/$recitationId/by_chapter/$chapterId',
        queryParameters: {'per_page': 300},
      );
      final files = response.data['audio_files'] as List? ?? [];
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
      final response = await _dio.get(
        '/search',
        queryParameters: {
          'q': query,
          'size': 20,
          'translations': translationId,
        },
      );
      final data = response.data as Map<String, dynamic>;
      final results = data['search']?['results'] as List? ?? [];
      return results.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Never _handleDioError(DioException e) {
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

final quranApiServiceProvider = Provider<QuranApiService>(
  (ref) => QuranApiService(),
);
