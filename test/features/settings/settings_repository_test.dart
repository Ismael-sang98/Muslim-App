import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/hive/models/settings_model.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_key.dart';
import 'package:namaz_vakti/features/settings/data/settings_repository.dart';
import 'package:namaz_vakti/features/settings/domain/app_settings.dart';

void main() {
  test('no record ⇒ defaults (every prayer but gunes, 10 min, system)', () {
    const settings = AppSettings();
    expect(toAppSettings(null), settings);
    expect(settings.isEnabled(PrayerKey.gunes), isFalse);
    expect(settings.isEnabled(PrayerKey.ogle), isTrue);
    expect(settings.hasDistrict, isFalse);
  });

  test('legacy model ↔ domain round trip', () {
    final model = SettingsModel.defaults()
      ..villeId = '9541'
      ..villeNom = 'ÜSKÜDAR'
      ..villeProvinceNom = 'İSTANBUL'
      ..langue = 'fr'
      ..hadithLangue = 'tr'
      ..themeMode = 'dark'
      ..minutesAvantRappel = 20;
    final settings = toAppSettings(model);
    expect(settings.language, AppLanguage.fr);
    expect(settings.themeMode, AppThemeMode.dark);
    expect(settings.reminderMinutes, 20);
    expect(toAppSettings(toSettingsModel(settings)), settings);
  });

  test('hadithLangue is always rewritten to the app language', () {
    final model = toSettingsModel(const AppSettings(language: AppLanguage.en));
    expect(model.langue, 'en');
    expect(model.hadithLangue, 'en');
  });

  test('unknown values fall back; missing toggles use the defaults', () {
    final model = SettingsModel.defaults()
      ..langue = 'de'
      ..themeMode = 'sepia'
      ..notificationsRaw = {'ogle': false};
    final settings = toAppSettings(model);
    expect(settings.language, AppLanguage.tr);
    expect(settings.themeMode, AppThemeMode.system);
    expect(settings.isEnabled(PrayerKey.ogle), isFalse);
    expect(settings.isEnabled(PrayerKey.imsak), isTrue);
  });
}
