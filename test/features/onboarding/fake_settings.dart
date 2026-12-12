import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:namaz_vakti/core/hive/models/settings_model.dart';
import 'package:namaz_vakti/features/settings/settings_provider.dart';

/// In-memory [SettingsNotifier]: records `updateCity` without Hive.
class FakeSettingsNotifier extends StateNotifier<SettingsModel>
    implements SettingsNotifier {
  FakeSettingsNotifier() : super(SettingsModel.defaults());

  final List<(String, String, String?)> savedCities = [];

  @override
  bool updateShouldNotify(SettingsModel old, SettingsModel current) => true;

  @override
  Future<void> updateCity(
    String villeId,
    String villeNom, {
    String? provinceNom,
  }) async {
    savedCities.add((villeId, villeNom, provinceNom));
    state = state
      ..villeId = villeId
      ..villeNom = villeNom;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
