import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../prayer_times/application/notification_sync.dart';
import '../../prayer_times/application/prayer_home_sync.dart';
import '../../prayer_times/application/prayer_providers.dart';
import '../../prayer_times/domain/prayer_key.dart';
import '../data/settings_repository.dart';
import '../domain/app_settings.dart';

/// The user's preferences and their side effects (docs/01 M5, INV-07):
/// every change of language, district, reminder delay or prayer toggle
/// replans the notifications through the serialised scheduler (TX-03).
class SettingsNotifier extends Notifier<AppSettings> {
  SettingsRepository get _repository => ref.read(settingsRepositoryProvider);

  @override
  AppSettings build() => ref.watch(settingsRepositoryProvider).read();

  Future<void> _save(AppSettings next) async {
    state = next;
    await _repository.update((_) => next);
  }

  Future<void> updateTheme(AppThemeMode mode) =>
      _save(state.copyWith(themeMode: mode));

  /// TX-06: localized channels and notifications (next scheduler run), then
  /// the widgets in the new language.
  Future<void> updateLanguage(AppLanguage language) async {
    if (language == state.language) return;
    await _save(state.copyWith(language: language));
    await ref.read(notificationSchedulerProvider).request();
    ref.read(prayerHomeSyncProvider).pushWidgets(state.districtId);
  }

  Future<void> updateReminderMinutes(int minutes) async {
    if (minutes == state.reminderMinutes) return;
    await _save(state.copyWith(reminderMinutes: minutes));
    await ref.read(notificationSchedulerProvider).request();
  }

  Future<void> togglePrayer(PrayerKey prayer, {required bool enabled}) async {
    await _save(state.withPrayer(prayer, enabled: enabled));
    await ref.read(notificationSchedulerProvider).request();
  }

  /// TX-05: saves the district, drops the old district's loader and replans
  /// from the new district's cache (an empty cache cancels every alarm).
  Future<void> updateDistrict({
    required String districtId,
    required String districtName,
    required String provinceName,
  }) async {
    final previous = state.districtId;
    await _save(
      state.copyWith(
        districtId: districtId,
        districtName: districtName,
        provinceName: provinceName,
      ),
    );
    if (previous.isNotEmpty && previous != districtId) {
      ref.invalidate(prayerDataProvider(previous));
    }
    await ref.read(notificationSchedulerProvider).request();
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

final themeModeProvider = Provider<ThemeMode>(
  (ref) => switch (ref.watch(settingsProvider).themeMode) {
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
    AppThemeMode.system => ThemeMode.system,
  },
);

/// App locale derived from the persisted language.
final appLocaleProvider = Provider<Locale>(
  (ref) => Locale(ref.watch(settingsProvider).language.name),
);
