/// One of the six daily time markers published by Diyanet, in canonical
/// order (docs/GLOSSARY.md §2). [index] is the persisted `prayerIndex`.
enum PrayerKey {
  imsak,
  gunes,
  ogle,
  ikindi,
  aksam,
  yatsi;

  /// Legacy persisted identifier (`'imsak'` … `'yatsi'`).
  String get id => name;

  /// The key whose [id] is [id], or `null` for an unknown identifier.
  static PrayerKey? fromId(String id) {
    for (final key in values) {
      if (key.id == id) return key;
    }
    return null;
  }
}
