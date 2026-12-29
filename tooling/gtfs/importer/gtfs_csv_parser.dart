import 'dart:convert';

/// Streaming RFC-4180 CSV parser and GTFS extended-time helper (`>= 24:00:00`).
class GtfsCsvParser {
  /// Parses a single CSV line into fields, handling quoted commas and escaped quotes.
  static List<String> parseLine(String line) {
    final clean = line.endsWith('\r') ? line.substring(0, line.length - 1) : line;
    final fields = <String>[];
    final buf = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < clean.length; i++) {
      final ch = clean[i];
      if (ch == '"') {
        if (inQuotes && i + 1 < clean.length && clean[i + 1] == '"') {
          buf.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (ch == ',' && !inQuotes) {
        fields.add(buf.toString().trim());
        buf.clear();
      } else {
        buf.write(ch);
      }
    }
    fields.add(buf.toString().trim());
    return fields;
  }

  /// Streams `(headerMap, rowFields)` from a UTF-8 byte stream without loading the file into RAM.
  static Stream<List<String>> streamRows(
    Stream<List<int>> byteStream, {
    required void Function(Map<String, int> headerIndex) onHeader,
  }) async* {
    var headerParsed = false;
    final lines = byteStream
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter());

    await for (final line in lines) {
      if (line.trim().isEmpty) continue;
      final fields = parseLine(line);
      if (!headerParsed) {
        headerParsed = true;
        final map = <String, int>{};
        for (var i = 0; i < fields.length; i++) {
          final key = fields[i].replaceAll('\uFEFF', '').trim();
          if (key.isNotEmpty) map[key] = i;
        }
        onHeader(map);
        continue;
      }
      yield fields;
    }
  }

  /// Parses GTFS `HH:MM:SS` (including extended hours >= 24:00:00) into seconds since midnight.
  /// Returns `null` if malformed.
  static int? parseGtfsTimeSeconds(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final parts = trimmed.split(':');
    if (parts.length != 3) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final s = int.tryParse(parts[2]);
    if (h == null || m == null || s == null) return null;
    if (h < 0 || m < 0 || m >= 60 || s < 0 || s >= 60) return null;
    return h * 3600 + m * 60 + s;
  }
}
