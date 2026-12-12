import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/location/location_repository.dart';
import 'package:namaz_vakti/features/qibla/application/qibla_notifier.dart';
import 'package:namaz_vakti/features/qibla/data/compass_repository.dart';
import 'package:namaz_vakti/features/qibla/domain/qibla_status.dart';

import '../../../helpers/fake_qibla.dart';

void main() {
  late FakeLocationRepository location;
  late FakeCompass compass;
  late ProviderContainer container;

  ProviderContainer start() {
    container = ProviderContainer(
      overrides: [
        locationRepositoryProvider.overrideWithValue(location),
        compassRepositoryProvider.overrideWithValue(compass),
      ],
    );
    addTearDown(container.dispose);
    container
      ..listen(qiblaProvider, (_, _) {})
      ..listen(qiblaAlignmentProvider, (_, _) {});
    return container;
  }

  QiblaStatus status() => container.read(qiblaProvider);
  QiblaNotifier qibla() => container.read(qiblaProvider.notifier);

  setUp(() {
    location = FakeLocationRepository();
    compass = FakeCompass();
    addTearDown(compass.close);
  });

  test('starts in Loading, then Ready with the İstanbul bearing', () async {
    start();
    expect(status(), isA<QiblaLoading>());
    await pumpEventQueue();
    final ready = status() as QiblaReady;
    expect(ready.bearing, closeTo(151.6, 0.2));
    expect(ready.approximate, isFalse);
  });

  test(
    'NoSensor is terminal: retry, resume and grant never leave it',
    () async {
      compass.hasSensor = false;
      start();
      await pumpEventQueue();
      expect(status(), isA<QiblaNoSensor>());
      compass.hasSensor = true;
      await qibla().retry();
      await qibla().onResumed();
      await qibla().requestPermission();
      expect(status(), isA<QiblaNoSensor>());
    },
  );

  test('the sensor is checked before the location service', () async {
    compass.hasSensor = false;
    location.serviceOn = false;
    start();
    await pumpEventQueue();
    expect(status(), isA<QiblaNoSensor>());
  });

  test('service off, then back on at resume ⇒ Ready', () async {
    location.serviceOn = false;
    start();
    await pumpEventQueue();
    expect(status(), isA<QiblaServiceDisabled>());
    await qibla().openLocationSettings();
    expect(location.locationSettingsOpened, 1);
    location.serviceOn = true;
    await qibla().onResumed();
    expect(status(), isA<QiblaReady>());
  });

  group('permission (ADR 0004 §7)', () {
    test('not granted yet ⇒ explanation first, no system dialog', () async {
      location.accessNow = LocationAccess.denied;
      start();
      await pumpEventQueue();
      expect(status(), isA<QiblaPermissionRationale>());
      expect(location.requests, 0);
    });

    test('continue + grant ⇒ Ready', () async {
      location.accessNow = LocationAccess.denied;
      start();
      await pumpEventQueue();
      await qibla().requestPermission();
      expect(location.requests, 1);
      expect(status(), isA<QiblaReady>());
    });

    test('continue + refuse ⇒ PermissionDenied; resume does not ask again; '
        '"Grant" does', () async {
      location
        ..accessNow = LocationAccess.denied
        ..accessAfterRequest = LocationAccess.denied;
      start();
      await pumpEventQueue();
      await qibla().requestPermission();
      expect(status(), isA<QiblaPermissionDenied>());
      await qibla().onResumed();
      expect(status(), isA<QiblaPermissionDenied>());
      expect(location.requests, 1);
      location.accessAfterRequest = LocationAccess.granted;
      await qibla().requestPermission();
      expect(location.requests, 2);
      expect(status(), isA<QiblaReady>());
    });

    test(
      'denied forever ⇒ settings; granted there ⇒ Ready on resume',
      () async {
        location.accessNow = LocationAccess.deniedForever;
        start();
        await pumpEventQueue();
        expect(status(), isA<QiblaPermissionDeniedForever>());
        await qibla().openAppSettings();
        expect(location.appSettingsOpened, 1);
        location.accessNow = LocationAccess.granted;
        await qibla().onResumed();
        expect(status(), isA<QiblaReady>());
      },
    );
  });

  group('position', () {
    test('timeout + last known ⇒ Ready approximate', () async {
      location
        ..fix = null
        ..lastFix = (latitude: 40.7128, longitude: -74.0060);
      start();
      await pumpEventQueue();
      final ready = status() as QiblaReady;
      expect(ready.approximate, isTrue);
      expect(ready.bearing, closeTo(58.5, 0.2));
    });

    test('timeout without last known ⇒ Unavailable, retry ⇒ Ready', () async {
      location.fix = null;
      start();
      await pumpEventQueue();
      expect(status(), isA<QiblaUnavailable>());
      location.fix = (latitude: 41.0082, longitude: 28.9784);
      await qibla().retry();
      expect(status(), isA<QiblaReady>());
    });

    test('resume leaves Ready alone', () async {
      start();
      await pumpEventQueue();
      final ready = status();
      location.fix = null;
      await qibla().onResumed();
      expect(status(), same(ready));
    });
  });

  group('alignment', () {
    test('no heading shown before a position', () async {
      location.fix = null;
      start();
      await pumpEventQueue();
      compass.controller.add(150);
      await pumpEventQueue();
      expect(container.read(qiblaAlignmentProvider), isNull);
    });

    test('follows the heading: 2.6° aligned, 11.6° not', () async {
      start();
      await pumpEventQueue();
      final bearing = (status() as QiblaReady).bearing;
      compass.controller.add(bearing - 2.6);
      await pumpEventQueue();
      expect(container.read(qiblaAlignedProvider), isTrue);
      compass.controller.add(bearing - 11.6);
      await pumpEventQueue();
      expect(container.read(qiblaAlignedProvider), isFalse);
      expect(
        container.read(qiblaAlignmentProvider)!.relative,
        closeTo(11.6, 1e-9),
      );
    });

    test('a compass failure ends in NoSensor', () async {
      start();
      await pumpEventQueue();
      qibla().sensorFailed();
      expect(status(), isA<QiblaNoSensor>());
      await qibla().retry();
      expect(status(), isA<QiblaNoSensor>());
    });
  });
}
