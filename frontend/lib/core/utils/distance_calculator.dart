import 'package:latlong2/latlong.dart';

/// Haversine distance and GTFS extended time (`>= 24:00:00`) utilities.
abstract final class DistanceCalculator {
  static const Distance _distance = Distance();

  static double metersBetween(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    return _distance.as(
      LengthUnit.Meter,
      LatLng(lat1, lon1),
      LatLng(lat2, lon2),
    );
  }

  /// Parses GTFS `HH:MM:SS` (including `>= 24:00:00`) into seconds since service midnight.
  static int? parseGtfsTimeSeconds(String raw) {
    final parts = raw.trim().split(':');
    if (parts.length != 3) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final s = int.tryParse(parts[2]);
    if (h == null || m == null || s == null) return null;
    if (h < 0 || m < 0 || m >= 60 || s < 0 || s >= 60) return null;
    return h * 3600 + m * 60 + s;
  }

  /// Formats GTFS seconds since midnight (handling `>= 24:00:00` as `+1d`).
  static String formatGtfsTime(int totalSeconds) {
    final nextDay = totalSeconds >= 86400;
    final norm = totalSeconds % 86400;
    final h = norm ~/ 3600;
    final m = (norm % 3600) ~/ 60;
    final hh = h.toString().padLeft(2, '0');
    final mm = m.toString().padLeft(2, '0');
    return nextDay ? '$hh:$mm (+1d)' : '$hh:$mm';
  }

  static int durationMinutes(int startSeconds, int endSeconds) {
    if (endSeconds < startSeconds) return 0;
    return ((endSeconds - startSeconds) / 60).ceil();
  }
}
