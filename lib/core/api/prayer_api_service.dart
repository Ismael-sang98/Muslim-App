import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_env.dart';
import 'app_exception.dart';
import 'dio_factory.dart';

/// Diyanet proxy client (docs/02_TRD_SPECIFICATION_TECHNIQUE.md §3.1).
///
/// Throws only [AppException] subtypes.
class PrayerApiService {
  static const String _baseUrl =
      '${AppEnv.prayerApiBaseUrl}/api/horaires/mensuel';

  final Dio _dio;

  PrayerApiService([Dio? dio]) : _dio = dio ?? DioFactory.create();

  Future<List<Map<String, dynamic>>> fetchMonthlyPrayers(String villeId) async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>(
        _baseUrl,
        queryParameters: {'ville': villeId},
      );
    } on DioException catch (e) {
      throw mapDioError(e, source: ApiSource.prayer);
    }

    final status = response.statusCode ?? 500;
    if (status != 200) {
      throw ApiException(AppErrorCode.netServer, params: {'status': status});
    }
    return decodeDiyanetDays(response.data);
  }
}

/// Decodes the `horaires` rows of a proxy payload, or throws
/// `PRAYER_INVALID_PAYLOAD` when the envelope is not a success.
List<Map<String, dynamic>> decodeDiyanetDays(Object? raw) {
  if (raw is Map && raw['success'] == true) {
    final rows = raw['horaires'];
    if (rows is List && rows.every((row) => row is Map)) {
      return [for (final row in rows) Map<String, dynamic>.from(row as Map)];
    }
  }
  throw const ApiException(AppErrorCode.prayerInvalidPayload);
}

final prayerApiServiceProvider = Provider<PrayerApiService>(
  (ref) => PrayerApiService(),
);
