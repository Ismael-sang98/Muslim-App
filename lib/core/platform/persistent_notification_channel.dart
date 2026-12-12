import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One step of the native persistent notification.
typedef PersistentStep = ({String title, int scheduledAtMillis});

/// `namaz_vakti/persistent_notification` (docs/02 §4.1): the native
/// countdown notification. Errors propagate so that the caller can fall
/// back on a Flutter notification (docs/01 M2 rule 7).
class PersistentNotificationChannel {
  const PersistentNotificationChannel([
    this._channel = const MethodChannel('namaz_vakti/persistent_notification'),
  ]);

  final MethodChannel _channel;

  /// Replaces the native countdown with [steps].
  Future<void> sync({
    required List<PersistentStep> steps,
    required String city,
    required String channelName,
    required String channelDescription,
  }) => _channel.invokeMethod<void>('sync', {
    'entries': [
      for (final step in steps)
        {'title': step.title, 'scheduledAtMillis': step.scheduledAtMillis},
    ],
    'city': city,
    'channelName': channelName,
    'channelDescription': channelDescription,
  });

  /// Removes the native countdown.
  Future<void> clear() => _channel.invokeMethod<void>('clear');
}

final persistentNotificationChannelProvider =
    Provider<PersistentNotificationChannel>(
      (_) => const PersistentNotificationChannel(),
    );
