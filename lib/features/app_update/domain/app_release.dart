import 'package:meta/meta.dart';

/// The latest GitHub release (docs/02 §3.4).
@immutable
class AppRelease {
  const AppRelease({required this.tag, required this.pageUrl, this.apkUrl});

  /// `tag_name`, e.g. `v2.8.0`.
  final String tag;

  /// `html_url` of the release.
  final String pageUrl;

  /// First `.apk` asset, when the release has one.
  final String? apkUrl;

  /// The tag without its leading `v`.
  String get version => tag.replaceFirst(RegExp('^v'), '');

  /// docs/01 M13 rule 2: the APK when available, otherwise the page.
  String get downloadUrl => apkUrl ?? pageUrl;
}

/// docs/01 §5.7: `(major, minor, patch)` of [tag] strictly above [current].
/// A non-numeric part counts as 0 (`3-beta` ⇒ 0, a known limit); the local
/// `+build` suffix is ignored.
bool isNewerVersion(String tag, String current) {
  final latest = _parts(tag.replaceFirst(RegExp('^v'), ''));
  final local = _parts(current.split('+').first);
  for (var i = 0; i < 3; i++) {
    if (latest[i] != local[i]) return latest[i] > local[i];
  }
  return false;
}

List<int> _parts(String version) {
  final parts = version.split('.');
  return [
    for (var i = 0; i < 3; i++)
      i < parts.length ? int.tryParse(parts[i]) ?? 0 : 0,
  ];
}
