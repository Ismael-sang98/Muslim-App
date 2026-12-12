import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:namaz_vakti/core/hive/models/horaires_jour_model.dart';
import 'package:namaz_vakti/core/hive/models/settings_model.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_schedule_rules.dart';

import 'builders.dart';
import 'fake_clock.dart';
import 'fixtures.dart';
import 'hive_test_env.dart';

void main() {
  test('FixedClock is frozen and advances explicitly', () {
    final clock = FixedClock();
    expect(clock(), DateTime(2026, 12, 11, 11, 58, 30));
    clock.advance(const Duration(minutes: 2));
    expect(clock(), DateTime(2026, 12, 11, 12, 0, 30));
  });

  test('monthSchedule builds a valid partial current month', () {
    expect(monthSchedule('2026-12', fromDay: 11), hasLength(21));
    final schedule = monthDays('2026-12', fromDay: 11);
    expect(
      isScheduleValidForMonth(schedule, '2026-12', referenceDate: referenceNow),
      isTrue,
    );
  });

  test('Diyanet v1 fixture (district 9541) has the captured 403 rows', () {
    final payload = loadJsonObjectFixture('diyanet_v1_9541_2026-12-11.json');
    final rows = payload['horaires'] as List<dynamic>;
    expect(payload['success'], isTrue);
    expect(rows, hasLength(403));
    final first = HorairesJourModel.fromJson(
      rows.first as Map<String, dynamic>,
    );
    expect(first.date, '2026-12-11');
  });

  group('HiveTestEnv', () {
    final hive = HiveTestEnv();
    setUp(hive.setUp);
    tearDown(hive.tearDown);

    test('round-trips SettingsModel through adapter 0', () async {
      final box = await Hive.openBox<SettingsModel>('settings');
      await box.put(0, settings(langue: 'fr'));
      expect(box.get(0)!.langue, 'fr');
      expect(box.get(0)!.villeId, '9541');
    });
  });
}
