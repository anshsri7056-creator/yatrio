import 'package:latlong2/latlong.dart';

class GtfsStopModel {
  const GtfsStopModel({
    required this.stopId,
    this.stopCode = '',
    required this.stopName,
    required this.stopLat,
    required this.stopLon,
    this.distanceMeters,
  });

  final String stopId;
  final String stopCode;
  final String stopName;
  final double stopLat;
  final double stopLon;
  final double? distanceMeters;

  LatLng get latLng => LatLng(stopLat, stopLon);

  GtfsStopModel copyWith({double? distanceMeters}) {
    return GtfsStopModel(
      stopId: stopId,
      stopCode: stopCode,
      stopName: stopName,
      stopLat: stopLat,
      stopLon: stopLon,
      distanceMeters: distanceMeters ?? this.distanceMeters,
    );
  }

  factory GtfsStopModel.fromMap(Map<String, Object?> map) {
    return GtfsStopModel(
      stopId: map['stop_id']?.toString() ?? '',
      stopCode: map['stop_code']?.toString() ?? '',
      stopName: map['stop_name']?.toString() ?? '',
      stopLat: (map['stop_lat'] as num?)?.toDouble() ?? 0.0,
      stopLon: (map['stop_lon'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
