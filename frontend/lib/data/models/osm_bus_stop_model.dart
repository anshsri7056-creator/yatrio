import 'package:latlong2/latlong.dart';

/// Represents a public transport stop or station retrieved from OpenStreetMap via Overpass.
class OsmBusStopModel {
  const OsmBusStopModel({
    required this.osmId,
    required this.osmType,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.stopCategory,
    this.tags = const {},
    this.distanceMeters,
    this.isCached = false,
  });

  final int osmId;
  final String osmType;
  final String name;
  final double latitude;
  final double longitude;

  /// One of: `bus_station`, `bus_stop`, `platform`, `stop_position`.
  final String stopCategory;
  final Map<String, String> tags;
  final double? distanceMeters;
  final bool isCached;

  LatLng get latLng => LatLng(latitude, longitude);
  bool get isStation => stopCategory == 'bus_station';

  String? get routeRef => tags['route_ref'] ?? tags['ref'];
  String? get operatorName => tags['operator'] ?? tags['network'];

  OsmBusStopModel copyWith({
    double? distanceMeters,
    bool? isCached,
  }) {
    return OsmBusStopModel(
      osmId: osmId,
      osmType: osmType,
      name: name,
      latitude: latitude,
      longitude: longitude,
      stopCategory: stopCategory,
      tags: tags,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      isCached: isCached ?? this.isCached,
    );
  }

  Map<String, dynamic> toJson() => {
        'osmId': osmId,
        'osmType': osmType,
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        'stopCategory': stopCategory,
        'tags': tags,
        'distanceMeters': distanceMeters,
      };

  factory OsmBusStopModel.fromJson(
    Map<String, dynamic> json, {
    bool isCached = false,
  }) {
    final rawTags = json['tags'];
    final parsedTags = <String, String>{};
    if (rawTags is Map) {
      for (final entry in rawTags.entries) {
        parsedTags[entry.key.toString()] = entry.value.toString();
      }
    }

    return OsmBusStopModel(
      osmId: (json['osmId'] as num?)?.toInt() ?? 0,
      osmType: json['osmType']?.toString() ?? 'node',
      name: json['name']?.toString() ?? 'Unnamed Bus Stop',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      stopCategory: json['stopCategory']?.toString() ?? 'bus_stop',
      tags: parsedTags,
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble(),
      isCached: isCached,
    );
  }
}
