class GtfsRouteModel {
  const GtfsRouteModel({
    required this.routeId,
    required this.agencyId,
    required this.routeShortName,
    required this.routeLongName,
    this.routeDesc = '',
    this.routeType = 3,
  });

  final String routeId;
  final String agencyId;
  final String routeShortName;
  final String routeLongName;
  final String routeDesc;
  final int routeType;

  String get displayName =>
      routeShortName.isNotEmpty ? routeShortName : routeLongName;

  factory GtfsRouteModel.fromMap(Map<String, Object?> map) {
    return GtfsRouteModel(
      routeId: map['route_id']?.toString() ?? '',
      agencyId: map['agency_id']?.toString() ?? '',
      routeShortName: map['route_short_name']?.toString() ?? '',
      routeLongName: map['route_long_name']?.toString() ?? '',
      routeDesc: map['route_desc']?.toString() ?? '',
      routeType: (map['route_type'] as num?)?.toInt() ?? 3,
    );
  }
}
