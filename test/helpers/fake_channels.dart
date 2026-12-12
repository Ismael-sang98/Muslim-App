import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/notifications/notification_plan.dart';
import 'package:namaz_vakti/core/notifications/notification_service.dart';
import 'package:namaz_vakti/l10n/app_localizations.dart';

/// Records the `namaz_vakti/persistent_notification` calls; [fail] makes
/// every call throw a [PlatformException] to exercise the Flutter fallback.
class FakePersistentChannel {
  FakePersistentChannel({this.fail = false});

  static const MethodChannel channel = MethodChannel(
    'namaz_vakti/persistent_notification',
  );

  bool fail;
  final List<MethodCall> calls = [];

  void install() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (fail) throw PlatformException(code: 'UNAVAILABLE');
          return null;
        });
  }

  void uninstall() => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .setMockMethodCallHandler(channel, null);
}

/// In-memory [NotificationGateway] recording what the planner asked for.
class FakeNotificationGateway implements NotificationGateway {
  FakeNotificationGateway({this.exact = true});

  bool exact;
  final List<String> log = [];
  final List<PlannedNotification> scheduled = [];
  final List<bool> modes = [];
  ({String title, String body})? persistent;
  String? channelsLocale;

  @override
  Future<void> ensureChannels(AppLocalizations l10n) async {
    channelsLocale = l10n.localeName;
    log.add('channels');
  }

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<bool> canScheduleExactAlarms() async => exact;

  @override
  Future<void> requestExactAlarmPermission() async {}

  @override
  Future<void> cancelAll() async {
    log.add('cancelAll');
    scheduled.clear();
    persistent = null;
  }

  @override
  Future<void> schedule(
    PlannedNotification notification, {
    required bool exact,
    required AppLocalizations l10n,
  }) async {
    scheduled.add(notification);
    modes.add(exact);
  }

  @override
  Future<void> showPersistent({
    required String title,
    required String body,
    required AppLocalizations l10n,
  }) async {
    log.add('showPersistent');
    persistent = (title: title, body: body);
  }

  @override
  Future<void> cancelPersistent() async {
    log.add('cancelPersistent');
    persistent = null;
  }
}
