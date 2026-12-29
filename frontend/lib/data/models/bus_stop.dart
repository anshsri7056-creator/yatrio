import 'dart:ui';

/// Bus stop or landmark with normalized coordinates for the local map canvas.
class BusStop {
  const BusStop({
    required this.id,
    required this.name,
    required this.area,
    required this.mapPoint,
    required this.distanceFromUserKm,
    this.isLandmark = false,
  });

  final String id;
  final String name;
  final String area;

  /// Normalized position (0.0..1.0) on the illustrative map canvas.
  final Offset mapPoint;
  final double distanceFromUserKm;
  final bool isLandmark;
}
