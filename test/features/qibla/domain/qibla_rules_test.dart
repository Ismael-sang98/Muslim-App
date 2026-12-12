import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/qibla/domain/qibla_rules.dart';

void main() {
  group('qiblaBearing (PRD §5.2)', () {
    test('İstanbul ≈ 151.6°, New York ≈ 58.5°', () {
      expect(qiblaBearing(41.0082, 28.9784), closeTo(151.6, 0.2));
      expect(qiblaBearing(40.7128, -74.0060), closeTo(58.5, 0.2));
    });

    test('always in [0, 360)', () {
      for (final (lat, lon) in [
        (48.8566, 2.3522),
        (-33.8688, 151.2093),
        (35.6762, 139.6503),
        (21.4225, 39.9),
      ]) {
        final bearing = qiblaBearing(lat, lon);
        expect(bearing, greaterThanOrEqualTo(0));
        expect(bearing, lessThan(360));
      }
    });
  });

  group('qiblaRelativeAngle / isAligned', () {
    test('2.6° is aligned, 11.6° is not (İstanbul bearing 151.6°)', () {
      final aligned = qiblaRelativeAngle(151.6, 149);
      final off = qiblaRelativeAngle(151.6, 140);
      expect(aligned, closeTo(2.6, 1e-9));
      expect(off, closeTo(11.6, 1e-9));
      expect(isAligned(aligned), isTrue);
      expect(isAligned(off), isFalse);
    });

    test('wraps around north in both directions', () {
      expect(qiblaRelativeAngle(2, 358), closeTo(4, 1e-9));
      expect(qiblaRelativeAngle(358, 2), closeTo(356, 1e-9));
      expect(isAligned(qiblaRelativeAngle(2, 358)), isTrue);
      expect(isAligned(qiblaRelativeAngle(358, 2)), isTrue);
    });

    test('the 5° bounds are excluded', () {
      expect(isAligned(5), isFalse);
      expect(isAligned(355), isFalse);
      expect(isAligned(4.99), isTrue);
      expect(isAligned(355.01), isTrue);
      expect(isAligned(0), isTrue);
    });
  });
}
