import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../time/istanbul_time.dart';
import 'notification_plan.dart';

/// What the notification planner needs from the system. The plan itself is
/// computed by `buildNotificationPlan`; implementations only execute it.
abstract interface class NotificationGateway {
  /// Creates or renames the localized channels (DEF-08, TX-06). Channel ids
  /// never change: Android keeps the user's per-channel settings.
  Future<void> ensureChannels(AppLocalizations l10n);

  /// Asks for `POST_NOTIFICATIONS` (Android 13+).
  Future<bool> requestPermission();

  /// Whether exact alarms are allowed (Android 12+).
  Future<bool> canScheduleExactAlarms();

  /// Opens the system screen that grants exact alarms (Android 12+).
  Future<void> requestExactAlarmPermission();

  /// Removes every pending alarm and shown notification.
  Future<void> cancelAll();

  /// Hands [notification] to the system.
  Future<void> schedule(
    PlannedNotification notification, {
    required bool exact,
    required AppLocalizations l10n,
  });

  /// Flutter fallback of the persistent notification (docs/01 M2 rule 7).
  Future<void> showPersistent({
    required String title,
    required String body,
    required AppLocalizations l10n,
  });

  /// Removes the Flutter persistent notification.
  Future<void> cancelPersistent();
}

/// [NotificationGateway] over `flutter_local_notifications`.
class NotificationService implements NotificationGateway {
  NotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  String? _channelsLocale;

  static const String _prayerChannelId = 'prayer_channel';
  static const String _persistentChannelId = 'prayer_persistent';

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Plugin start-up, then the channels so that they show in the system
  /// settings from the first launch.
  Future<void> init(AppLocalizations l10n) async {
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    await ensureChannels(l10n);
  }

  @override
  Future<void> ensureChannels(AppLocalizations l10n) async {
    if (!Platform.isAndroid || _channelsLocale == l10n.localeName) return;
    final android = _android;
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        _prayerChannelId,
        l10n.prayerChannelName,
        description: l10n.prayerChannelDescription,
        importance: Importance.high,
      ),
    );
    await android?.createNotificationChannel(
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
    _channelsLocale = l10n.localeName;
  }

  @override
  Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ?? false;

  @override
  Future<bool> canScheduleExactAlarms() async {
    if (!Platform.isAndroid) return true;
    return await _android?.canScheduleExactNotifications() ?? false;
  }

  @override
  Future<void> requestExactAlarmPermission() async =>
      _android?.requestExactAlarmsPermission();

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  @override
  Future<void> schedule(
    PlannedNotification notification, {
    required bool exact,
    required AppLocalizations l10n,
  }) => _plugin.zonedSchedule(
    notification.id,
    notification.title,
    notification.body,
    istanbulInstant(notification.at),
    NotificationDetails(
      android: AndroidNotificationDetails(
        _prayerChannelId,
        l10n.prayerChannelName,
        channelDescription: l10n.prayerChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
    ),
    androidScheduleMode: exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle,
    uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
  );

  @override
  Future<void> showPersistent({
    required String title,
    required String body,
    required AppLocalizations l10n,
  }) => _plugin.show(
    persistentNotificationId,
    title,
    body,
    NotificationDetails(
      android: AndroidNotificationDetails(
        _persistentChannelId,
        l10n.persistentChannelName,
        channelDescription: l10n.persistentChannelDescription,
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
        color: AppColors.brandGreen,
        icon: 'ic_notification_mosque',
        category: AndroidNotificationCategory.event,
      ),
    ),
  );

  @override
  Future<void> cancelPersistent() => _plugin.cancel(persistentNotificationId);
}

/// The process-wide notification service, initialised by `bootstrap`.
final NotificationService notificationService = NotificationService();

final notificationGatewayProvider = Provider<NotificationGateway>(
  (_) => notificationService,
);
