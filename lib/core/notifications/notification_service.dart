import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../api/app_exception.dart';
import '../hive/hive_service.dart';
import '../log/app_log.dart';
import '../hive/models/horaires_jour_model.dart';
import '../utils/localized_names.dart';
import '../../l10n/app_localizations.dart';

typedef _UpcomingPrayer = ({
  String key,
  String time,
  tz.TZDateTime scheduledAt,
});

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'prayer_channel';
  static const String _channelName = 'Namaz Bildirimleri';

  static const String _persistentChannelId = 'prayer_persistent';
  static const int _persistentId = 999999;
  static String? _persistentChannelLanguage;

  static const _batteryChannel = MethodChannel('namaz_vakti/battery');
  static const _persistentNotificationChannel = MethodChannel(
    'namaz_vakti/persistent_notification',
  );

  static Future<void> init() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
    );

    // Crée les canaux Android explicitement dès le démarrage
    // → visibles dans Paramètres > Notifications dès le premier lancement
    if (Platform.isAndroid) {
      final impl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await impl?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );
      await _ensurePersistentChannel();
    }
  }

  static Future<void> _ensurePersistentChannel() async {
    if (!Platform.isAndroid) return;
    final settings = HiveService.getOrCreateSettings();
    if (_persistentChannelLanguage == settings.langue) return;

    final l10n = _l10n;
    final impl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await impl?.createNotificationChannel(
      AndroidNotificationChannel(
        _persistentChannelId,
        l10n.persistentChannelName,
        description: l10n.persistentChannelDescription,
        importance: Importance.low,
        playSound: false,
        enableVibration: false,
        showBadge: false,
      ),
    );
    _persistentChannelLanguage = settings.langue;
  }

  static Future<bool> requestPermission() async {
    if (Platform.isIOS) {
      final impl = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final granted = await impl?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    } else if (Platform.isAndroid) {
      final impl = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await impl?.requestNotificationsPermission();
      return granted ?? false;
    }
    return false;
  }

  static Future<bool> isIgnoringBatteryOptimizations() async {
    if (!Platform.isAndroid) return true;
    try {
      return await _batteryChannel.invokeMethod<bool>(
            'isIgnoringBatteryOptimizations',
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestBatteryOptimizationExemption() async {
    if (!Platform.isAndroid) return;
    try {
      await _batteryChannel.invokeMethod('requestIgnoreBatteryOptimizations');
    } catch (e) {
      AppLog.w(
        'Battery optimization request failed',
        code: AppErrorCode.platformChannelFailed,
        error: e,
        name: 'NotificationService',
      );
    }
  }

  static Future<void> scheduleMonthlyPrayers({
    required List<HorairesJourModel> horaires,
    required Map<String, bool> notificationsActives,
    required int minutesAvantRappel,
  }) async {
    await _plugin.cancelAll();

    final istanbulTz = tz.getLocation('Europe/Istanbul');
    final nowTz = tz.TZDateTime.now(istanbulTz);
    final maxDays = Platform.isIOS ? 10 : 31;

    final canExact = await canScheduleExactAlarms();
    final scheduleMode = canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    int scheduled = 0;
    int failed = 0;

    for (final jour in horaires) {
      final dateParts = jour.date.split('-');
      if (dateParts.length < 3) continue;
      final year = int.tryParse(dateParts[0]);
      final month = int.tryParse(dateParts[1]);
      final day = int.tryParse(dateParts[2]);
      if (year == null || month == null || day == null) continue;

      for (
        int prayerIndex = 0;
        prayerIndex < HorairesJourModel.prayerKeys.length;
        prayerIndex++
      ) {
        final prayerKey = HorairesJourModel.prayerKeys[prayerIndex];
        if (notificationsActives[prayerKey] != true) continue;

        final timeStr = jour.timeForPrayer(prayerKey);
        final timeParts = timeStr.split(':');
        if (timeParts.length < 2) continue;
        final hour = int.tryParse(timeParts[0]);
        final minute = int.tryParse(timeParts[1]);
        if (hour == null || minute == null) continue;

        final prayerTz = tz.TZDateTime(
          istanbulTz,
          year,
          month,
          day,
          hour,
          minute,
        );
        if (prayerTz.difference(nowTz).inDays >= maxDays) continue;

        const details = NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            importance: Importance.high,
            priority: Priority.high,
            playSound: true,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        );

        // IDs unique par année/mois/jour/prière — dernier chiffre 0=rappel 1=heure exacte
        final baseId =
            (year % 100) * 100000 +
            month * 10000 +
            day * 100 +
            prayerIndex * 10;

        // Reminder notification (X minutes before)
        final reminderTz = prayerTz.subtract(
          Duration(minutes: minutesAvantRappel),
        );
        if (reminderTz.isAfter(nowTz)) {
          try {
            await _plugin.zonedSchedule(
              baseId,
              _buildTitle(prayerKey),
              _buildBody(prayerKey, minutesAvantRappel),
              reminderTz,
              details,
              androidScheduleMode: scheduleMode,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
            );
            scheduled++;
          } catch (e) {
            failed++;
            AppLog.w(
              'Reminder failed: $prayerKey ${jour.date}',
              error: e,
              name: 'NotificationService',
            );
          }
        }

        // At-time notification (exact prayer time)
        if (prayerTz.isAfter(nowTz)) {
          try {
            await _plugin.zonedSchedule(
              baseId + 1,
              _buildAtTimeTitle(prayerKey),
              _buildAtTimeBody(prayerKey),
              prayerTz,
              details,
              androidScheduleMode: scheduleMode,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
            );
            scheduled++;
          } catch (e) {
            failed++;
            AppLog.w(
              'At-time failed: $prayerKey ${jour.date}',
              error: e,
              name: 'NotificationService',
            );
          }
        }
      }
    }

    AppLog.d(
      'Scheduling done — ok: $scheduled, errors: $failed, exactAlarms: $canExact',
      name: 'NotificationService',
    );

    // Re-show persistent notification after cancelAll()
    await updatePersistentNotification(horaires);
  }

  /// Localizations resolved from the persisted app language (no BuildContext
  /// is available when notifications are scheduled in the background).
  static AppLocalizations get _l10n {
    final lang = HiveService.getOrCreateSettings().langue;
    return lookupAppLocalizations(Locale(lang));
  }

  static String _buildAtTimeTitle(String prayerKey) {
    final l10n = _l10n;
    return l10n.notifAtTimeTitle(prayerName(l10n, prayerKey));
  }

  static String _buildAtTimeBody(String prayerKey) {
    final l10n = _l10n;
    return l10n.notifAtTimeBody(prayerName(l10n, prayerKey));
  }

  static String _buildTitle(String prayerKey) {
    final l10n = _l10n;
    return l10n.notifReminderTitle(prayerName(l10n, prayerKey));
  }

  static String _buildBody(String prayerKey, int minutes) {
    final l10n = _l10n;
    return l10n.notifReminderBody(prayerName(l10n, prayerKey), minutes);
  }

  static Future<void> updatePersistentNotification(
    List<HorairesJourModel> horaires,
  ) async {
    if (!Platform.isAndroid) return;

    final istanbulTz = tz.getLocation('Europe/Istanbul');
    final now = tz.TZDateTime.now(istanbulTz);
    final upcoming = _upcomingPrayers(horaires, now: now, location: istanbulTz);
    if (upcoming.isEmpty) {
      try {
        await _persistentNotificationChannel.invokeMethod<void>('clear');
      } catch (_) {
        await _plugin.cancel(_persistentId);
      }
      return;
    }

    final l10n = _l10n;
    final settings = HiveService.getOrCreateSettings();
    final next = upcoming.first;
    final duration = _formatRemaining(next.scheduledAt.difference(now), l10n);
    final city = settings.villeNom.trim();
    final body = city.isEmpty
        ? l10n.persistentTimeRemaining(duration)
        : '${l10n.persistentTimeRemaining(duration)}  •  $city';
    await _ensurePersistentChannel();

    try {
      await _persistentNotificationChannel.invokeMethod<void>('sync', {
        'entries': [
          for (final prayer in upcoming)
            {
              'title': '🕌 ${prayerName(l10n, prayer.key)}  •  ${prayer.time}',
              'scheduledAtMillis': prayer.scheduledAt.millisecondsSinceEpoch,
            },
        ],
        'city': city,
        'channelName': l10n.persistentChannelName,
        'channelDescription': l10n.persistentChannelDescription,
      });
      return;
    } catch (error) {
      AppLog.w(
        'Native persistent notification unavailable; using Flutter fallback',
        code: AppErrorCode.platformChannelFailed,
        error: error,
        name: 'NotificationService',
      );
    }

    await _plugin.show(
      _persistentId,
      '🕌 ${prayerName(l10n, next.key)}  •  ${next.time}',
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _persistentChannelId,
          l10n.persistentChannelName,
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          autoCancel: false,
          showWhen: false,
          playSound: false,
          enableVibration: false,
          silent: true,
          onlyAlertOnce: true,
          channelShowBadge: false,
          color: const Color(0xFF2EA85D),
          icon: 'ic_notification_mosque',
          category: AndroidNotificationCategory.event,
        ),
      ),
    );
  }

  static List<_UpcomingPrayer> _upcomingPrayers(
    List<HorairesJourModel> horaires, {
    required tz.TZDateTime now,
    required tz.Location location,
  }) {
    final upcoming = <_UpcomingPrayer>[];

    for (final schedule in horaires) {
      final dateParts = schedule.date.split('-');
      if (dateParts.length != 3) continue;
      final year = int.tryParse(dateParts[0]);
      final month = int.tryParse(dateParts[1]);
      final day = int.tryParse(dateParts[2]);
      if (year == null || month == null || day == null) continue;

      for (final key in HorairesJourModel.prayerKeys) {
        final time = schedule.timeForPrayer(key);
        final timeParts = time.split(':');
        if (timeParts.length != 2) continue;
        final hour = int.tryParse(timeParts[0]);
        final minute = int.tryParse(timeParts[1]);
        if (hour == null || minute == null) continue;
        if (hour < 0 || hour > 23 || minute < 0 || minute > 59) continue;

        final scheduledAt = tz.TZDateTime(
          location,
          year,
          month,
          day,
          hour,
          minute,
        );
        if (!scheduledAt.isAfter(now)) continue;
        upcoming.add((key: key, time: time, scheduledAt: scheduledAt));
      }
    }

    upcoming.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return upcoming;
  }

  static String _formatRemaining(Duration remaining, AppLocalizations l10n) {
    final totalMinutes = ((remaining.inSeconds + 59) ~/ 60).clamp(0, 1440);
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (hours > 0) {
      return l10n.persistentDurationHoursMinutes(hours, minutes);
    }
    return l10n.persistentDurationMinutes(minutes);
  }

  static Future<bool> canScheduleExactAlarms() async {
    if (!Platform.isAndroid) return true;
    final impl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await impl?.canScheduleExactNotifications() ?? false;
  }

  static Future<void> requestExactAlarmPermission() async {
    if (!Platform.isAndroid) return;
    final impl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await impl?.requestExactAlarmsPermission();
  }

  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}
