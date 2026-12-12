import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The device compass (flutter_compass) behind a plain heading stream.
class CompassRepository {
  const CompassRepository();

  /// Whether the device has a compass.
  bool get hasSensor => FlutterCompass.events != null;

  /// Headings in degrees clockwise from north, or `null` when the device
  /// has no compass (`COMPASS_NO_SENSOR`). Readings without a heading are
  /// dropped.
  Stream<double>? headings() => FlutterCompass.events
      ?.map((event) => event.heading)
      .where((heading) => heading != null)
      .cast<double>();
}

final compassRepositoryProvider = Provider<CompassRepository>(
  (_) => const CompassRepository(),
);
