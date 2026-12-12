import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/hive/hive_service.dart';
import '../../../core/hive/models/settings_model.dart';
import '../domain/app_settings.dart';

/// Hive `settings` box, key 0 (docs/02 §4.4, docs/04): the only reader and
/// writer of [SettingsModel] (typeId 0, field indexes unchanged).
abstract interface class SettingsRepository {
  AppSettings read();

  Future<void> update(AppSettings Function(AppSettings current) change);
}

class HiveSettingsRepository implements SettingsRepository {
  HiveSettingsRepository(this._box);

  final Box<SettingsModel> Function() _box;
  static const int _key = 0;

  @override
  AppSettings read() => toAppSettings(_box().get(_key));

  @override
  Future<void> update(AppSettings Function(AppSettings current) change) async {
    final box = _box();
    final next = change(toAppSettings(box.get(_key)));
    await box.put(_key, toSettingsModel(next));
  }
}

/// Legacy model → domain; a missing record yields the defaults.
AppSettings toAppSettings(SettingsModel? model) {
  if (model == null) return const AppSettings();
  return AppSettings(
    districtId: model.villeId,
    districtName: model.villeNom,
    provinceName: model.villeProvinceNom ?? '',
    language: AppLanguage.fromCode(model.langue),
    themeMode: AppThemeMode.fromId(model.themeMode),
    enabledPrayers: {
      ...AppSettings.defaultEnabledPrayers,
      for (final MapEntry(:key, :value) in model.notificationsRaw.entries)
        if (key is String && value is bool) key: value,
    },
    reminderMinutes: model.minutesAvantRappel,
  );
}

/// Domain → legacy model. `hadithLangue` is always rewritten to the app
/// language and never read (docs/07 slice 6).
SettingsModel toSettingsModel(AppSettings settings) => SettingsModel()
  ..villeId = settings.districtId
  ..villeNom = settings.districtName
  ..villeProvinceNom = settings.provinceName
  ..langue = settings.language.name
  ..hadithLangue = settings.language.name
  ..themeMode = settings.themeMode.name
  ..notificationsRaw = Map<dynamic, dynamic>.of(settings.enabledPrayers)
  ..minutesAvantRappel = settings.reminderMinutes;

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (_) => HiveSettingsRepository(() => HiveService.settingsBox),
);
