import 'package:url_launcher/url_launcher.dart';

import '../api/app_exception.dart';
import '../log/app_log.dart';

/// Opens [url] in an external app (browser, mail). Failures are logged and
/// ignored; the URL itself is never logged.
Future<void> openExternal(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } on Object catch (error) {
    AppLog.w(
      'External link not opened',
      code: AppErrorCode.platformChannelFailed,
      error: error,
      name: 'ExternalLinks',
    );
  }
}
