/// Formatting helpers for distances, ETAs, and journey timestamps.
abstract final class Formatters {
  static String distanceMeters(int meters) {
    if (meters >= 1000) {
      final km = meters / 1000.0;
      return '${km.toStringAsFixed(1)} km';
    }
    return '$meters m';
  }

  static String walkingDistanceKm(double km) {
    return '${km.toStringAsFixed(1)} km walk';
  }

  static String etaMinutes(int minutes) {
    if (minutes <= 1) return '1 min';
    return '$minutes min';
  }

  static String journeyTimestamp(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day}/${dt.month}/${dt.year} • $hour:$minute $period';
  }
}
