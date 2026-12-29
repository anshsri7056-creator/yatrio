class GtfsTripModel {
  const GtfsTripModel({
    required this.tripId,
    required this.routeId,
    required this.serviceId,
    this.tripHeadsign = '',
    this.directionId = 0,
    this.shapeId = '',
  });

  final String tripId;
  final String routeId;
  final String serviceId;
  final String tripHeadsign;
  final int directionId;
  final String shapeId;

  factory GtfsTripModel.fromMap(Map<String, Object?> map) {
    return GtfsTripModel(
      tripId: map['trip_id']?.toString() ?? '',
      routeId: map['route_id']?.toString() ?? '',
      serviceId: map['service_id']?.toString() ?? '',
      tripHeadsign: map['trip_headsign']?.toString() ?? '',
      directionId: (map['direction_id'] as num?)?.toInt() ?? 0,
      shapeId: map['shape_id']?.toString() ?? '',
    );
  }
}
