import '../../../core/hive/models/horaires_jour_model.dart';
import '../data/prayer_times_mapper.dart';
import '../domain/prayer_data_state.dart';

/// Transitional view for code not yet migrated (notifications, widgets,
/// settings, calendar — slices 4, 6, 11) that still expects Hive models.
/// Removed once its last caller is migrated.
extension LegacyPrayerHoraires on PrayerDataLoaded {
  List<HorairesJourModel> get horaires =>
      schedule.days.map(dailyTimesToModel).toList();
}
