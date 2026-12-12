import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/api/dio_factory.dart';
import '../../../core/log/app_log.dart';

/// Bytes received so far and expected total (`<= 0` when unknown).
typedef DownloadProgress = void Function(int received, int total);

/// CDN of the hadith editions (fawazahmed0/hadith-api, no key).
///
/// The body is received compressed so its `Content-Length` is the progress
/// total, then inflated and decoded off the UI thread (ADR 0008).
class HadithApi {
  HadithApi([Dio? dio]) : _dio = dio ?? DioFactory.create(decompress: false);

  static const String _logName = 'Hadith';
  static const String _base =
      'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions';

  final Dio _dio;

  /// Raw JSON of [edition]: `.min.json` first, `.json` on 404/5xx.
  ///
  /// Throws only [AppException]s: network failures mapped by [mapDioError],
  /// a body that is not JSON is `HADITH_PARSE_ERROR`.
  Future<Object?> fetchEdition(
    String edition, {
    DownloadProgress? onProgress,
  }) async {
    try {
      final response = await _getWithFallback(edition, onProgress);
      return await _decode(response);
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

  Future<Response<Object?>> _getWithFallback(
    String edition,
    DownloadProgress? onProgress,
  ) async {
    try {
      return await _get('$_base/$edition.min.json', onProgress);
    } on DioException catch (e) {
      final status = e.response?.statusCode ?? 0;
      if (e.type == DioExceptionType.badResponse &&
          (status == 404 || status >= 500)) {
        AppLog.d('.min.json → $status, retrying with .json', name: _logName);
        return _get('$_base/$edition.json', onProgress);
      }
      rethrow;
    }
  }

  Future<Response<Object?>> _get(String url, DownloadProgress? onProgress) =>
      _dio.get<Object?>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          headers: const {HttpHeaders.acceptEncodingHeader: 'gzip'},
        ),
        onReceiveProgress: onProgress,
      );

  static Future<Object?> _decode(Response<Object?> response) async {
    final data = response.data;
    if (data is List<int>) {
      final encoding = response.headers.value(
        HttpHeaders.contentEncodingHeader,
      );
      final gzipped = encoding?.toLowerCase().contains('gzip') ?? false;
      return compute(_decodeBytes, (data, gzipped));
    }
    return data is String ? jsonDecode(data) : data;
  }
}

/// Isolate entry point: an edition is several megabytes of JSON.
Object? _decodeBytes((List<int>, bool) input) {
  final (bytes, gzipped) = input;
  List<int> plain;
  try {
    plain = gzipped ? gzip.decode(bytes) : bytes;
  } on Object catch (e) {
    throw FormatException('invalid gzip body: $e');
  }
  return jsonDecode(utf8.decode(plain));
}

final hadithApiProvider = Provider<HadithApi>((_) => HadithApi());
