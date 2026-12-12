import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/notification_service.dart';
import '../../../core/platform/battery_channel.dart';
import '../../prayer_times/application/notification_sync.dart';

/// `pendingOnboardingPermissions` (docs/03 §2.2): armed when onboarding
/// completes, consumed by `MainShell` on its first frame, so that the
/// permission dialogs no longer race the onboarding screen's disposal.
class PendingOnboardingPermissions extends Notifier<bool> {
  @override
  bool build() => false;

  void arm() => state = true;

  /// Asks for the notification permission and the battery exemption, then
  /// replans, once. Does nothing when not armed.
  Future<void> runIfPending() async {
    if (!state) return;
    state = false;
    await ref.read(notificationGatewayProvider).requestPermission();
    await ref.read(batteryChannelProvider).requestExemption();
    unawaited(ref.read(notificationSchedulerProvider).request());
  }
}

final pendingOnboardingPermissionsProvider =
    NotifierProvider<PendingOnboardingPermissions, bool>(
      PendingOnboardingPermissions.new,
    );
