import 'package:meta/meta.dart';

import '../../prayer_times/domain/prayer_key.dart';

/// Appearance setting (docs/01 M5), persisted as its [name].
enum AppThemeMode {
  light,
  dark,
  system;

  static AppThemeMode fromId(String id) => values.firstWhere(
    (mode) => mode.name == id,
    orElse: () => AppThemeMode.system,
  );
}

/// The app-wide language (UI, content, notifications, widgets).
enum AppLanguage {
  tr,
  en,
  fr;

  static AppLanguage fromCode(String code) => values.firstWhere(
    (language) => language.name == code,
    orElse: () => AppLanguage.tr,
  );
}

/// Reminder delays offered (docs/01 M5), in minutes.
const List<int> reminderOptions = [10, 20, 30];

/// The user's preferences (`AppSettings`, docs/GLOSSARY.md), immutable.
@immutable
class AppSettings {
  const AppSettings({
    this.districtId = '',
    this.districtName = '',
    this.provinceName = '',
    this.language = AppLanguage.tr,
    this.themeMode = AppThemeMode.system,
    this.enabledPrayers = defaultEnabledPrayers,
    this.reminderMinutes = 10,
  });

  /// Every prayer notifies except `gunes` (docs/01 M5).
  static const Map<String, bool> defaultEnabledPrayers = {
    'imsak': true,
    'gunes': false,
    'ogle': true,
    'ikindi': true,
    'aksam': true,
    'yatsi': true,
  };

  final String districtId;
  final String districtName;
  final String provinceName;
  final AppLanguage language;
  final AppThemeMode themeMode;

  /// Per-prayer notification toggles, keyed by `PrayerKey.id`.
  final Map<String, bool> enabledPrayers;
  final int reminderMinutes;

  /// `isOnboardingComplete` (docs/GLOSSARY.md).
  bool get hasDistrict => districtId.isNotEmpty;

  bool isEnabled(PrayerKey prayer) => enabledPrayers[prayer.id] ?? false;

  AppSettings copyWith({
    String? districtId,
    String? districtName,
    String? provinceName,
    AppLanguage? language,
    AppThemeMode? themeMode,
    Map<String, bool>? enabledPrayers,
    int? reminderMinutes,
  }) => AppSettings(
    districtId: districtId ?? this.districtId,
    districtName: districtName ?? this.districtName,
    provinceName: provinceName ?? this.provinceName,
    language: language ?? this.language,
    themeMode: themeMode ?? this.themeMode,
    enabledPrayers: enabledPrayers ?? this.enabledPrayers,
    reminderMinutes: reminderMinutes ?? this.reminderMinutes,
  );

  /// [prayer] switched to [enabled], the other toggles unchanged.
  AppSettings withPrayer(PrayerKey prayer, {required bool enabled}) =>
      copyWith(enabledPrayers: {...enabledPrayers, prayer.id: enabled});

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.districtId == districtId &&
      other.districtName == districtName &&
      other.provinceName == provinceName &&
      other.language == language &&
      other.themeMode == themeMode &&
      _sameToggles(other.enabledPrayers, enabledPrayers) &&
      other.reminderMinutes == reminderMinutes;

  @override
  int get hashCode => Object.hash(
    districtId,
    districtName,
    provinceName,
    language,
    themeMode,
    Object.hashAllUnordered(
      enabledPrayers.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    reminderMinutes,
  );

  static bool _sameToggles(Map<String, bool> a, Map<String, bool> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
}
