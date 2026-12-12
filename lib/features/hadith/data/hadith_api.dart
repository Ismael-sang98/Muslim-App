import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/api/dio_factory.dart';
import '../../../core/log/app_log.dart';

/// CDN of the hadith editions (fawazahmed0/hadith-api, no key).
class HadithApi {
  HadithApi([Dio? dio]) : _dio = dio ?? DioFactory.create();

  static const String _logName = 'Hadith';
  static const String _base =
      'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions';

  final Dio _dio;

  /// Raw JSON of [edition]: `.min.json` first, `.json` on 404/5xx.
  ///
  /// Throws only [AppException]s: network failures mapped by [mapDioError],
  /// a body that is not JSON is `HADITH_PARSE_ERROR`.
  Future<Object?> fetchEdition(String edition) async {
    try {
      final response = await _getWithFallback(edition);
      final data = response.data;
      return data is String ? jsonDecode(data) : data;
    } on DioException catch (e) {
      final error = mapDioError(e, source: ApiSource.hadith);
      AppLog.w('Fetch failed: $edition', name: _logName, code: error.code);
      throw error;
    } on FormatException catch (e) {
      AppLog.w(
        'Malformed edition: $edition',
        name: _logName,
        code: AppErrorCode.hadithParseError,
        error: e,
      );
      throw ApiException(AppErrorCode.hadithParseError, cause: e);
    }
  }

  Future<Response<Object?>> _getWithFallback(String edition) async {
    try {
      return await _dio.get<Object?>('$_base/$edition.min.json');
    } on DioException catch (e) {
      final status = e.response?.statusCode ?? 0;
      if (e.type == DioExceptionType.badResponse &&
          (status == 404 || status >= 500)) {
        AppLog.d('.min.json → $status, retrying with .json', name: _logName);
        return _dio.get<Object?>('$_base/$edition.json');
      }
      rethrow;
    }
  }
}

final hadithApiProvider = Provider<HadithApi>((_) => HadithApi());
