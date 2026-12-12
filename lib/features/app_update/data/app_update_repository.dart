import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/api/dio_factory.dart';
import '../../../core/log/app_log.dart';
import '../domain/app_release.dart';

/// GitHub Releases of the app (docs/02 §3.4). No user data is sent.
class AppUpdateRepository {
  AppUpdateRepository(this._dio);

  final Dio _dio;

  static const String latestReleaseUrl =
      'https://api.github.com/repos/Ismael-sang98/Muslim-App/releases/latest';
  static const Duration timeout = Duration(seconds: 8);

  /// The latest release, or `null` on any failure (`UPDATE_CHECK_FAILED`,
  /// silent — docs/01 M13 rule 3).
  Future<AppRelease?> latestRelease() async {
    try {
      final response = await _dio.get<Object?>(latestReleaseUrl);
      return decodeRelease(response.data);
    } on Object catch (error) {
      AppLog.w(
        'Update check failed',
        code: AppErrorCode.updateCheckFailed,
        error: error,
        name: 'AppUpdate',
      );
      return null;
    }
  }
}

/// `{tag_name, html_url, assets:[{name, browser_download_url}]}`, or `null`
/// when the payload has no usable tag.
AppRelease? decodeRelease(Object? json) {
  if (json case {
    'tag_name': final String tag,
    'html_url': final String page,
  } when tag.isNotEmpty) {
    String? apk;
    if (json['assets'] case final List<Object?> assets) {
      for (final asset in assets) {
        if (asset case {
          'name': final String name,
          'browser_download_url': final String url,
        } when name.endsWith('.apk')) {
          apk = url;
          break;
        }
      }
    }
    return AppRelease(tag: tag, pageUrl: page, apkUrl: apk);
  }
  return null;
}

final appUpdateRepositoryProvider = Provider<AppUpdateRepository>(
  (_) => AppUpdateRepository(
    DioFactory.create(
      connectTimeout: AppUpdateRepository.timeout,
      receiveTimeout: AppUpdateRepository.timeout,
      headers: {'Accept': 'application/vnd.github+json'},
    ),
  ),
);

/// Installed version name (`pubspec` `version`, without `+build`).
final installedVersionProvider = FutureProvider<String>(
  (_) async => (await PackageInfo.fromPlatform()).version,
);
