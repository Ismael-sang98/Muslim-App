import 'dart:math';

/// Kaaba latitude, degrees north (docs/01_PRD.md §5.2).
const double kaabaLatitude = 21.4225;

/// Kaaba longitude, degrees east (docs/01_PRD.md §5.2).
const double kaabaLongitude = 39.8262;

/// Half-width, in degrees, of the window counted as facing the Qibla.
const double qiblaAlignmentTolerance = 5;

/// Initial great-circle bearing, in degrees clockwise from true north, from
/// [latitude]/[longitude] to the Kaaba, in `[0, 360)` (PRD §5.2).
double qiblaBearing(double latitude, double longitude) {
  const toRadians = pi / 180;
  final userLatitude = latitude * toRadians;
  const kaabaLat = kaabaLatitude * toRadians;
  final longitudeDelta = (kaabaLongitude - longitude) * toRadians;

  final x = sin(longitudeDelta) * cos(kaabaLat);
  final y =
      cos(userLatitude) * sin(kaabaLat) -
      sin(userLatitude) * cos(kaabaLat) * cos(longitudeDelta);

  return _normalize(atan2(x, y) / toRadians);
}

/// Angle of the Qibla relative to where the phone points, in `[0, 360)`.
double qiblaRelativeAngle(double bearing, double heading) =>
    _normalize(bearing - heading);

/// True when [relativeAngle] is within [qiblaAlignmentTolerance] of 0°.
bool isAligned(double relativeAngle) =>
    relativeAngle < qiblaAlignmentTolerance ||
    relativeAngle > 360 - qiblaAlignmentTolerance;

double _normalize(double degrees) => (degrees % 360 + 360) % 360;
