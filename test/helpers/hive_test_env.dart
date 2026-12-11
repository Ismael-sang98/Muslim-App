import 'dart:io';

import 'package:hive/hive.dart';
import 'package:namaz_vakti/core/hive/models/horaires_jour_model.dart';
import 'package:namaz_vakti/core/hive/models/prayer_cache_model.dart';
import 'package:namaz_vakti/core/hive/models/settings_model.dart';

/// Temporary Hive environment with the persisted adapters 0/1/2 registered.
///
/// ```dart
/// final hive = HiveTestEnv();
/// setUp(hive.setUp);
/// tearDown(hive.tearDown);
/// ```
class HiveTestEnv {
  Directory? _directory;

  Directory get directory => _directory!;

  Future<void> setUp() async {
    _directory = await Directory.systemTemp.createTemp('namaz_hive_test_');
    Hive.init(directory.path);
    // Registration order MUST match typeId order: 0, 1, 2.
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(SettingsModelAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(HorairesJourModelAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(PrayerCacheModelAdapter());
    }
  }

  Future<void> tearDown() async {
    await Hive.close();
    final directory = _directory;
    _directory = null;
    if (directory != null && directory.existsSync()) {
      await directory.delete(recursive: true);
    }
  }
}
