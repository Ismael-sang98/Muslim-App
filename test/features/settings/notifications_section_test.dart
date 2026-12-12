import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/features/prayer_times/application/notification_sync.dart';
import 'package:namaz_vakti/features/prayer_times/application/prayer_providers.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_key.dart';
import 'package:namaz_vakti/features/settings/data/settings_repository.dart';
import 'package:namaz_vakti/features/settings/domain/app_settings.dart';
import 'package:namaz_vakti/features/settings/presentation/widgets/notifications_section.dart';

import '../../helpers/builders.dart';
import '../../helpers/fake_settings.dart';
import '../../helpers/pump_app.dart';

void main() {
  testWidgets('a toggle saves the prayer and requests a replan (DEF-08)', (
    tester,
  ) async {
    final repository = InMemorySettingsRepository(
      const AppSettings(districtId: '9541'),
    );
    final scheduler = RecordingScheduler();
    await pumpApp(
      tester,
      const SingleChildScrollView(child: NotificationsSection()),
      locale: const Locale('fr'),
      theme: AppTheme.darkTheme,
      overrides: [
        settingsRepositoryProvider.overrideWithValue(repository),
        notificationSchedulerProvider.overrideWithValue(scheduler.scheduler),
        todayPrayerTimesProvider.overrideWith(
          (_, _) => dayTimes('2026-12-12', ogle: '12:39'),
        ),
      ],
    );
    await tester.pumpAndSettle();

    // Localized names and today's times.
    expect(find.text('Lever du soleil'), findsOneWidget);
    expect(find.text('12:39'), findsOneWidget);

    final switches = find.byType(Switch);
    expect(switches, findsNWidgets(6));
    await tester.tap(switches.at(PrayerKey.gunes.index));
    await tester.pumpAndSettle();

    expect(repository.current.isEnabled(PrayerKey.gunes), isTrue);
    expect(scheduler.runs, hasLength(1));
  });
}
