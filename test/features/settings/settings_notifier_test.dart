import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/prayer_times/application/notification_sync.dart';
import 'package:namaz_vakti/features/prayer_times/application/prayer_providers.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_data_state.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_key.dart';
import 'package:namaz_vakti/features/settings/application/settings_notifier.dart';
import 'package:namaz_vakti/features/settings/data/settings_repository.dart';
import 'package:namaz_vakti/features/settings/domain/app_settings.dart';

import '../../helpers/fake_settings.dart';

/// Counts how often each district's loader is (re)built.
class _CountingPrayerData extends PrayerDataNotifier {
  static final Map<String, int> builds = {};

  @override
  PrayerDataState build(String arg) {
    builds.update(arg, (n) => n + 1, ifAbsent: () => 1);
    return const PrayerDataLoading();
  }
}

void main() {
  late InMemorySettingsRepository repository;
  late RecordingScheduler scheduler;
  late ProviderContainer container;

  SettingsNotifier notifier() => container.read(settingsProvider.notifier);
  AppSettings state() => container.read(settingsProvider);

  setUp(() {
    _CountingPrayerData.builds.clear();
    repository = InMemorySettingsRepository(
      const AppSettings(
        districtId: '9541',
        districtName: 'ÜSKÜDAR',
        provinceName: 'İSTANBUL',
      ),
    );
    scheduler = RecordingScheduler();
    container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(repository),
        notificationSchedulerProvider.overrideWithValue(scheduler.scheduler),
        prayerDataProvider.overrideWith(_CountingPrayerData.new),
      ],
    );
  });
  tearDown(() => container.dispose());

  test('reads the persisted settings', () {
    expect(state().districtId, '9541');
  });

  test(
    'TX-05: a new district invalidates the old loader and replans',
    () async {
      container.listen(prayerDataProvider('9541'), (_, _) {});
      expect(_CountingPrayerData.builds['9541'], 1);

      await notifier().updateDistrict(
        districtId: '9822',
        districtName: 'MUŞ (Merkez)',
        provinceName: 'MUŞ',
      );
      await container.pump();

      expect(_CountingPrayerData.builds['9541'], 2);
      expect(repository.current.districtId, '9822');
      expect(state().provinceName, 'MUŞ');
      expect(scheduler.runs, hasLength(1));
    },
  );

  test('TX-06: a new language is saved, then replans', () async {
    await notifier().updateLanguage(AppLanguage.fr);
    expect(repository.current.language, AppLanguage.fr);
    expect(container.read(appLocaleProvider).languageCode, 'fr');
    expect(scheduler.runs, hasLength(1));
  });

  test('the same language changes nothing', () async {
    await notifier().updateLanguage(AppLanguage.tr);
    expect(scheduler.runs, isEmpty);
    expect(repository.writes, 0);
  });

  test('reminder delay and toggles replan', () async {
    await notifier().updateReminderMinutes(30);
    await notifier().togglePrayer(PrayerKey.gunes, enabled: true);
    expect(state().reminderMinutes, 30);
    expect(state().isEnabled(PrayerKey.gunes), isTrue);
    expect(scheduler.runs, hasLength(2));
  });

  test('theme does not replan', () async {
    await notifier().updateTheme(AppThemeMode.dark);
    expect(state().themeMode, AppThemeMode.dark);
    expect(scheduler.runs, isEmpty);
  });
}
