import 'package:latlong2/latlong.dart';

/// Persistent favourite OSM bus stop saved by the user.
class FavouriteStopModel {
  const FavouriteStopModel({
    required this.id,
    required this.osmId,
    this.osmType = 'node',
    required this.stopName,
    this.stopCategory = 'bus_stop',
    required this.latitude,
    required this.longitude,
    this.tags = const {},
    this.createdAt,
  });

  final String id;
  final int osmId;
  final String osmType;
  final String stopName;
  final String stopCategory;
  final double latitude;
  final double longitude;
  final Map<String, String> tags;
  final DateTime? createdAt;

  LatLng get latLng => LatLng(latitude, longitude);

  Map<String, dynamic> toJson() => {
        'id': id,
        'osmId': osmId,
        'osmType': osmType,
        'stopName': stopName,
        'stopCategory': stopCategory,
        'latitude': latitude,
        'longitude': longitude,
        'tags': tags,
        if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      };

  factory FavouriteStopModel.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    final parsedTags = <String, String>{};
    if (rawTags is Map) {
      for (final entry in rawTags.entries) {
        parsedTags[entry.key.toString()] = entry.value.toString();
      }
    }
    return FavouriteStopModel(
      id: json['id']?.toString() ?? '',
      osmId: (json['osmId'] as num?)?.toInt() ?? 0,
      osmType: json['osmType']?.toString() ?? 'node',
      stopName: json['stopName']?.toString() ?? 'Bus Stop',
      stopCategory: json['stopCategory']?.toString() ?? 'bus_stop',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      tags: parsedTags,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}
