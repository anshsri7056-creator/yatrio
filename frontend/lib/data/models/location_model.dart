import 'package:latlong2/latlong.dart';

/// Represents a geographical location returned by Nominatim or stored in offline cache.
class LocationModel {
  const LocationModel({
    required this.displayName,
    required this.shortName,
    required this.latitude,
    required this.longitude,
    this.addressLine = '',
    this.osmType = '',
    this.osmId = 0,
    this.isCached = false,
    this.cachedAt,
  });

  final String displayName;
  final String shortName;
  final double latitude;
  final double longitude;
  final String addressLine;
  final String osmType;
  final int osmId;
  final bool isCached;
  final DateTime? cachedAt;

  LatLng get latLng => LatLng(latitude, longitude);

  LocationModel copyWith({
    bool? isCached,
    DateTime? cachedAt,
  }) {
    return LocationModel(
      displayName: displayName,
      shortName: shortName,
      latitude: latitude,
      longitude: longitude,
      addressLine: addressLine,
      osmType: osmType,
      osmId: osmId,
      isCached: isCached ?? this.isCached,
      cachedAt: cachedAt ?? this.cachedAt,
    );
  }

  factory LocationModel.fromNominatimJson(Map<String, dynamic> json) {
    final lat = double.tryParse(json['lat']?.toString() ?? '') ?? 0.0;
    final lon = double.tryParse(json['lon']?.toString() ?? '') ?? 0.0;
    final display = (json['display_name']?.toString() ?? '').trim();
    final named = (json['name']?.toString() ?? '').trim();
    final parts = display.split(',').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    final short = named.isNotEmpty
        ? named
        : (parts.isNotEmpty ? parts.first : 'Selected Location');
    final addr = parts.length > 1 ? parts.skip(1).take(3).join(', ') : display;

    return LocationModel(
      displayName: display.isNotEmpty ? display : short,
      shortName: short,
      latitude: lat,
      longitude: lon,
      addressLine: addr,
      osmType: json['osm_type']?.toString() ?? '',
      osmId: int.tryParse(json['osm_id']?.toString() ?? '') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'displayName': displayName,
        'shortName': shortName,
        'latitude': latitude,
        'longitude': longitude,
        'addressLine': addressLine,
        'osmType': osmType,
        'osmId': osmId,
        'cachedAt': cachedAt?.toIso8601String(),
      };

  factory LocationModel.fromJson(Map<String, dynamic> json, {bool isCached = false}) {
    return LocationModel(
      displayName: json['displayName']?.toString() ?? '',
      shortName: json['shortName']?.toString() ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      addressLine: json['addressLine']?.toString() ?? '',
      osmType: json['osmType']?.toString() ?? '',
      osmId: (json['osmId'] as num?)?.toInt() ?? 0,
      isCached: isCached,
      cachedAt: json['cachedAt'] != null
          ? DateTime.tryParse(json['cachedAt'].toString())
          : null,
    );
  }
}
