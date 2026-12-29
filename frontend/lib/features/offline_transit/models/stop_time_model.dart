class GtfsStopTimeModel {
  const GtfsStopTimeModel({
    required this.tripId,
    required this.arrivalTime,
    required this.departureTime,
    required this.arrivalSeconds,
    required this.departureSeconds,
    required this.stopId,
    required this.stopSequence,
    this.stopName = '',
    this.stopLat = 0,
    this.stopLon = 0,
  });

  final String tripId;
  final String arrivalTime;
  final String departureTime;
  final int arrivalSeconds;
  final int departureSeconds;
  final String stopId;
  final int stopSequence;
  final String stopName;
  final double stopLat;
  final double stopLon;

  factory GtfsStopTimeModel.fromMap(Map<String, Object?> map) {
    return GtfsStopTimeModel(
      tripId: map['trip_id']?.toString() ?? '',
      arrivalTime: map['arrival_time']?.toString() ?? '',
      departureTime: map['departure_time']?.toString() ?? '',
      arrivalSeconds: (map['arrival_seconds'] as num?)?.toInt() ?? 0,
      departureSeconds: (map['departure_seconds'] as num?)?.toInt() ?? 0,
      stopId: map['stop_id']?.toString() ?? '',
      stopSequence: (map['stop_sequence'] as num?)?.toInt() ?? 0,
      stopName: map['stop_name']?.toString() ?? '',
      stopLat: (map['stop_lat'] as num?)?.toDouble() ?? 0.0,
      stopLon: (map['stop_lon'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
