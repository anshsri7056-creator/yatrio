import 'package:latlong2/latlong.dart';

class GtfsShapePointModel {
  const GtfsShapePointModel({
    required this.shapeId,
    required this.lat,
    required this.lon,
    required this.sequence,
    this.distTraveled = 0.0,
  });

  final String shapeId;
  final double lat;
  final double lon;
  final int sequence;
  final double distTraveled;

  LatLng get latLng => LatLng(lat, lon);

  factory GtfsShapePointModel.fromMap(Map<String, Object?> map) {
    return GtfsShapePointModel(
      shapeId: map['shape_id']?.toString() ?? '',
      lat: (map['shape_pt_lat'] as num?)?.toDouble() ?? 0.0,
      lon: (map['shape_pt_lon'] as num?)?.toDouble() ?? 0.0,
      sequence: (map['shape_pt_sequence'] as num?)?.toInt() ?? 0,
      distTraveled: (map['shape_dist_traveled'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
