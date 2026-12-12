import 'package:flutter/widgets.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../core/api/app_exception.dart';
import '../core/audio/quran_audio_handler.dart';
import '../core/hive/hive_service.dart';
import '../core/hive/models/settings_model.dart';
import '../core/notifications/notification_service.dart';
import '../l10n/app_localizations.dart';
import 'error_handlers.dart';

/// Cold-start sequence (docs/03_APPFLOW.md, DEF-18): error handlers first,
/// then time zone, Hive, notifications and the audio session.
///
/// Returns the [StorageException] that prevents the app from starting
/// (unreadable user-data box), or `null` when the app can run.
Future<StorageException?> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();

  tz.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));

  try {
    await HiveService.init();
  } on StorageException catch (e) {
    return e;
  }
  await _applyDeviceLanguageOnFirstLaunch();

  await notificationService.init(
    lookupAppLocalizations(Locale(HiveService.getOrCreateSettings().langue)),
  );
  await initializeQuranAudioService();
  return null;
}

/// On the very first launch (no settings yet), pick the app language from the
/// device locale when it's one we support (tr/en/fr); otherwise default to tr.
Future<void> _applyDeviceLanguageOnFirstLaunch() async {
  final box = HiveService.settingsBox;
  if (box.isNotEmpty) return; // returning user — keep their choice

  const supported = {'tr', 'en', 'fr'};
  final deviceLang =
      WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  final lang = supported.contains(deviceLang) ? deviceLang : 'tr';

  final defaults = SettingsModel.defaults()
    ..langue = lang
    ..hadithLangue = lang;
  await box.put(0, defaults);
}
