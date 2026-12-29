/// Query normalization helpers for offline GTFS stop and route autocomplete.
abstract final class SearchNormalizer {
  static final RegExp _multiSpace = RegExp(r'\s+');

  /// Trims leading/trailing whitespace and collapses internal runs of spaces.
  static String normalizeQuery(String raw) {
    return raw.trim().replaceAll(_multiSpace, ' ');
  }

  /// Lowercased normalized query for case-insensitive matching.
  static String normalizeLower(String raw) {
    return normalizeQuery(raw).toLowerCase();
  }
}
