import 'dart:ui';

/// Sample bus route definition with illustrative stops, polyline, and schedule.
class BusRoute {
  const BusRoute({
    required this.id,
    required this.busNumber,
    required this.durationMinutes,
    required this.boardingStopId,
    required this.boardingStopName,
    required this.destinationStopId,
    required this.destinationStopName,
    required this.stopCount,
    required this.walkingDistanceKm,
    required this.keyStopNames,
    required this.allStopNames,
    required this.polylinePoints,
    required this.sampleDepartures,
    required this.frequencyText,
    required this.operatingHours,
  });

  final String id;
  final String busNumber;
  final int durationMinutes;
  final String boardingStopId;
  final String boardingStopName;
  final String destinationStopId;
  final String destinationStopName;
  final int stopCount;
  final double walkingDistanceKm;

  /// Highlighted milestone stops shown on the Route timeline tab.
  final List<String> keyStopNames;

  /// Complete illustrative list of stops shown on the Stops tab.
  final List<String> allStopNames;

  /// Normalized (0.0..1.0) polyline waypoints drawn on the local map canvas.
  final List<Offset> polylinePoints;
  final List<String> sampleDepartures;
  final String frequencyText;
  final String operatingHours;
}
