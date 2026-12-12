import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

import '../api/app_exception.dart';
import '../log/app_log.dart';

/// The only caller of `home_widget` (docs/06 §2). Keys are immutable
/// (docs/02 §4.2): `next_label`, `city`, `date`, `language_code`,
/// `prayer_schedule_json`, `p_{key}_name`, `p_{key}_time`.
class HomeWidgetBridge {
  const HomeWidgetBridge();

  /// Fully qualified: the classes live in the Gradle namespace, not under
  /// the application id `home_widget` would prefix (DEF-24).
  static const List<String> providers = [
    'com.example.namaz_vakti.NextPrayerWidgetProvider',
    'com.example.namaz_vakti.PrayerTimesWidgetProvider',
  ];

  /// Stores [data] then redraws both widgets. Failures (no widget placed,
  /// plugin missing) are logged and ignored.
  Future<void> push(Map<String, String> data) async {
    try {
      for (final MapEntry(:key, :value) in data.entries) {
        await HomeWidget.saveWidgetData<String>(key, value);
      }
      for (final provider in providers) {
        await HomeWidget.updateWidget(qualifiedAndroidName: provider);
      }
    } on Object catch (error) {
      AppLog.w(
        'Home widgets not updated',
        code: AppErrorCode.platformChannelFailed,
        error: error,
        name: 'HomeWidgetBridge',
      );
    }
  }
}

final homeWidgetBridgeProvider = Provider<HomeWidgetBridge>(
  (_) => const HomeWidgetBridge(),
);
