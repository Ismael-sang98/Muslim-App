/// Age class of a cached schedule (docs/01_PRD.md §5.4, DEF-13).
enum DataFreshness {
  /// Younger than 24 h: no network call needed.
  fresh,

  /// 24 h to 48 h (legacy name `offline`): shown, refreshed in background.
  aging,

  /// 48 h or older.
  stale,
}

/// docs/01_PRD.md §5.4: `fresh ⇔ age < 24 h ; stale ⇔ age ≥ 48 h`.
DataFreshness freshnessOf(DateTime cachedAt, DateTime now) {
  final age = now.difference(cachedAt);
  if (age < const Duration(hours: 24)) return DataFreshness.fresh;
  if (age >= const Duration(hours: 48)) return DataFreshness.stale;
  return DataFreshness.aging;
}
