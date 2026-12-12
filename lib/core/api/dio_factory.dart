import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import 'app_exception.dart';

/// Remote source of a request; selects the source-specific status mapping
/// of docs/02_TRD_SPECIFICATION_TECHNIQUE.md §3.
enum ApiSource { prayer, quran, hadith, update }

/// Builds the single `Dio` of each source (docs/06_CODING_RULES.md §4.5).
abstract final class DioFactory {
  static const Duration defaultConnectTimeout = Duration(seconds: 10);
  static const Duration defaultReceiveTimeout = Duration(seconds: 15);

  static Dio create({
    String baseUrl = '',
    Duration connectTimeout = defaultConnectTimeout,
    Duration receiveTimeout = defaultReceiveTimeout,
    Map<String, Object?> headers = const {},
    List<Interceptor> interceptors = const [],
    bool decompress = true,
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: connectTimeout,
        receiveTimeout: receiveTimeout,
        headers: headers,
      ),
    );
    dio.interceptors.addAll(interceptors);
    if (!decompress) {
      // The compressed `Content-Length` stays the progress total (ADR 0008);
      // the caller inflates the bytes itself.
      dio.httpClientAdapter = IOHttpClientAdapter(
        createHttpClient: () => HttpClient()..autoUncompress = false,
      );
    }
    return dio;
  }
}

/// The only translation of a [DioException] into an [AppException].
///
/// An [AppException] carried by the exception (e.g. from an interceptor) is
/// returned as is.
AppException mapDioError(DioException e, {required ApiSource source}) {
  final carried = e.error;
  if (carried is AppException) return carried;

  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return ApiException(AppErrorCode.netTimeout, cause: e);
    case DioExceptionType.badResponse:
      return _mapStatus(e.response?.statusCode ?? 500, source, e);
    case DioExceptionType.connectionError:
    case DioExceptionType.badCertificate:
    case DioExceptionType.cancel:
    case DioExceptionType.unknown:
      return ApiException(AppErrorCode.netOffline, cause: e);
  }
}

AppException _mapStatus(int status, ApiSource source, DioException cause) {
  final code = switch (source) {
    ApiSource.prayer => switch (status) {
      400 => AppErrorCode.netBadRequest,
      429 => AppErrorCode.netRateLimited,
      503 => AppErrorCode.diyanetStructureChanged,
      504 => AppErrorCode.netTimeout, // DEF-09
      _ => AppErrorCode.netServer,
    },
    ApiSource.quran => switch (status) {
      401 || 403 => AppErrorCode.quranKeyRejected,
      _ => AppErrorCode.netServer,
    },
    ApiSource.hadith || ApiSource.update => AppErrorCode.netServer,
  };
  return ApiException(
    code,
    params: code == AppErrorCode.netServer ? {'status': status} : const {},
    cause: cause,
  );
}
