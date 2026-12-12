import 'package:namaz_vakti/core/notifications/notification_scheduler.dart';
import 'package:namaz_vakti/features/settings/data/settings_repository.dart';
import 'package:namaz_vakti/features/settings/domain/app_settings.dart';

/// In-memory [SettingsRepository] (no Hive).
class InMemorySettingsRepository implements SettingsRepository {
  InMemorySettingsRepository([this.current = const AppSettings()]);

  AppSettings current;
  int writes = 0;

  @override
  AppSettings read() => current;

  @override
  Future<void> update(AppSettings Function(AppSettings) change) async {
    current = change(current);
    writes++;
  }
}

/// Records the scheduler runs instead of touching the system.
class RecordingScheduler {
  final List<ScheduleScope> runs = [];
  late final NotificationScheduler scheduler = NotificationScheduler(
    (scope) async => runs.add(scope),
  );
}
