import 'dart:math';

/// Returns the initial bearing, in degrees clockwise from true north, from
/// [latitude]/[longitude] to the Kaaba.
double calculateQiblaBearing(double latitude, double longitude) {
  const kaabaLatitude = 21.4225 * pi / 180;
  const kaabaLongitude = 39.8262 * pi / 180;
  final userLatitude = latitude * pi / 180;
  final userLongitude = longitude * pi / 180;
  final longitudeDelta = kaabaLongitude - userLongitude;

  final x = sin(longitudeDelta) * cos(kaabaLatitude);
  final y =
      cos(userLatitude) * sin(kaabaLatitude) -
      sin(userLatitude) * cos(kaabaLatitude) * cos(longitudeDelta);

  return (atan2(x, y) * 180 / pi + 360) % 360;
}
