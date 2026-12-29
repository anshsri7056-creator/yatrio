import 'package:latlong2/latlong.dart';

/// Represents a dynamically computed OSRM route between two geographical coordinates.
class OsmRouteModel {
  const OsmRouteModel({
    required this.origin,
    required this.destination,
    required this.polylinePoints,
    required this.distanceMeters,
    required this.durationSeconds,
    this.summary = '',
    this.isCached = false,
    this.fetchedAt,
  });

  final LatLng origin;
  final LatLng destination;
  final List<LatLng> polylinePoints;
  final double distanceMeters;
  final double durationSeconds;
  final String summary;
  final bool isCached;
  final DateTime? fetchedAt;

  double get distanceKm => distanceMeters / 1000.0;
  int get durationMinutes => (durationSeconds / 60.0).ceil().clamp(1, 9999);

  OsmRouteModel copyWith({
    bool? isCached,
    DateTime? fetchedAt,
  }) {
    return OsmRouteModel(
      origin: origin,
      destination: destination,
      polylinePoints: polylinePoints,
      distanceMeters: distanceMeters,
      durationSeconds: durationSeconds,
      summary: summary,
      isCached: isCached ?? this.isCached,
      fetchedAt: fetchedAt ?? this.fetchedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'originLat': origin.latitude,
        'originLng': origin.longitude,
        'destLat': destination.latitude,
        'destLng': destination.longitude,
        'points': polylinePoints
            .map((p) => [p.latitude, p.longitude])
            .toList(growable: false),
        'distanceMeters': distanceMeters,
        'durationSeconds': durationSeconds,
        'summary': summary,
        'fetchedAt': fetchedAt?.toIso8601String(),
      };

  factory OsmRouteModel.fromJson(Map<String, dynamic> json, {bool isCached = false}) {
    final rawPoints = (json['points'] as List<dynamic>? ?? const []);
    final points = rawPoints
        .whereType<List<dynamic>>()
        .where((pair) => pair.length >= 2)
        .map(
          (pair) => LatLng(
            (pair[0] as num).toDouble(),
            (pair[1] as num).toDouble(),
          ),
        )
        .toList(growable: false);

    return OsmRouteModel(
      origin: LatLng(
        (json['originLat'] as num).toDouble(),
        (json['originLng'] as num).toDouble(),
      ),
      destination: LatLng(
        (json['destLat'] as num).toDouble(),
        (json['destLng'] as num).toDouble(),
      ),
      polylinePoints: points,
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble() ?? 0.0,
      durationSeconds: (json['durationSeconds'] as num?)?.toDouble() ?? 0.0,
      summary: json['summary']?.toString() ?? '',
      isCached: isCached,
      fetchedAt: json['fetchedAt'] != null
          ? DateTime.tryParse(json['fetchedAt'].toString())
          : null,
    );
  }
}
