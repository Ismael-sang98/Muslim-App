import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/utils/qibla_calculator.dart';

void main() {
  group('Qibla bearing', () {
    test('calculates known bearings from Istanbul and New York', () {
      expect(calculateQiblaBearing(41.0082, 28.9784), closeTo(151.6, 0.2));
      expect(calculateQiblaBearing(40.7128, -74.0060), closeTo(58.5, 0.2));
    });

    test('always returns a normalized compass bearing', () {
      for (final point in [
        (48.8566, 2.3522),
        (-33.8688, 151.2093),
        (35.6762, 139.6503),
      ]) {
        final bearing = calculateQiblaBearing(point.$1, point.$2);
        expect(bearing, greaterThanOrEqualTo(0));
        expect(bearing, lessThan(360));
      }
    });
  });
}
