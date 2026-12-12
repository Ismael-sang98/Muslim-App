/// Normalizes an LRU list of cached surahs and keeps only the most recent
/// [limit] valid, unique chapter identifiers (PRD §5.12, TX-09).
List<int> boundedSurahCacheOrder(
  Iterable<Object?> current, {
  int? accessedChapterId,
  int limit = 18,
}) {
  if (limit <= 0) return const [];
  final result = <int>[];
  for (final value in current) {
    if (value is! int || value < 1 || value > 114) continue;
    result.remove(value);
    result.add(value);
  }
  if (accessedChapterId != null &&
      accessedChapterId >= 1 &&
      accessedChapterId <= 114) {
    result.remove(accessedChapterId);
    result.add(accessedChapterId);
  }
  if (result.length <= limit) return result;
  return result.sublist(result.length - limit);
}
