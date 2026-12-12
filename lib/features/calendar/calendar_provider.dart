import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/hive/models/horaires_jour_model.dart';
import '../prayer_times/application/legacy_prayer_bridge.dart';
import '../prayer_times/application/prayer_providers.dart';
import '../prayer_times/domain/prayer_data_state.dart';
import '../settings/application/settings_notifier.dart';

final calendarDataProvider = Provider<List<HorairesJourModel>>((ref) {
  final settings = ref.watch(settingsProvider);
  final state = ref.watch(prayerDataProvider(settings.districtId));
  if (state is PrayerDataLoaded) return state.horaires;
  return [];
});
