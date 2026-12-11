import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/notification_service.dart';
import '../../../core/time/clock.dart';
import '../../../core/utils/localized_names.dart';
import '../../../core/widgets/home_widget_service.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/settings_provider.dart';
import '../domain/prayer_data_state.dart';
import '../domain/prayer_key.dart';
import 'legacy_prayer_bridge.dart';
import 'prayer_effects.dart';
import 'prayer_providers.dart';

/// Keeps the native surfaces (home-screen widgets, persistent notification,
/// scheduled notifications) in step with the home screen (docs/01 M1 rule 9).
class PrayerHomeSync {
  const PrayerHomeSync(this._ref);

  final Ref _ref;

  /// App returned to the foreground.
  void onResumed(String districtId) {
    _ref.read(currentTimeProvider.notifier).refresh();
    unawaited(
      _ref.read(prayerDataProvider(districtId).notifier).refreshIfNeeded(),
    );
    _ref.invalidate(exactAlarmGrantedProvider);
    final state = _ref.read(prayerDataProvider(districtId));
    if (state is PrayerDataLoaded) {
      _ref.read(prayerEffectsProvider).scheduleLoaded(state.schedule);
    }
    pushWidgets(districtId);
  }

  /// The next prayer changed: refresh widgets and the persistent notification.
  void onNextPrayerChanged(String districtId) {
    pushWidgets(districtId);
    final state = _ref.read(prayerDataProvider(districtId));
    if (state is PrayerDataLoaded) {
      unawaited(
        NotificationService.updatePersistentNotification(state.horaires),
      );
    }
  }

  /// Opens the system screen that grants exact alarms (Android 12+).
  Future<void> requestExactAlarms() async {
    await NotificationService.requestExactAlarmPermission();
    _ref.invalidate(exactAlarmGrantedProvider);
  }

  /// Pushes today's times and the cached schedule to the native widgets.
  void pushWidgets(String districtId) {
    final state = _ref.read(prayerDataProvider(districtId));
    final today = _ref.read(todayPrayerTimesProvider(districtId));
    if (state is! PrayerDataLoaded || today == null) return;
    final settings = _ref.read(settingsProvider);
    final lang = settings.langue;
    final l10n = lookupAppLocalizations(Locale(lang));
    final now = _ref.read(clockProvider)();
    unawaited(
      HomeWidgetService.update(
        prayers: [
          for (final key in PrayerKey.values)
            (
              key: key.id,
              name: prayerName(l10n, key.id),
              time: today.timeOf(key),
            ),
        ],
        label: l10n.nextPrayer,
        cityId: districtId,
        city: settings.villeNom,
        date: '${now.day} ${localizedMonth(lang, now.month)} ${now.year}',
        languageCode: lang,
        schedule: state.horaires,
      ),
    );
  }
}

final prayerHomeSyncProvider = Provider<PrayerHomeSync>(PrayerHomeSync.new);
