import 'package:latlong2/latlong.dart';

import '../../core/constants/api_constants.dart';
import '../../core/errors/osm_exceptions.dart';
import '../../core/network/api_client.dart';
import '../models/osm_bus_stop_model.dart';

/// Overpass API client for discovering mapped OSM bus stops and bus stations.
class OverpassService {
  OverpassService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;
  static const Distance _distance = Distance();

  Future<List<OsmBusStopModel>> fetchNearbyBusStops({
    required double latitude,
    required double longitude,
    int radiusMeters = ApiConstants.defaultBusStopRadiusMeters,
  }) async {
    final origin = LatLng(latitude, longitude);

    try {
      final backendUri =
          Uri.parse('${ApiConstants.backendBaseUrl}/api/v1/osm/stops/nearby')
              .replace(
        queryParameters: {
          'lat': latitude.toString(),
          'lng': longitude.toString(),
          'radius': radiusMeters.toString(),
        },
      );
      final backendDecoded = await _apiClient.getJson(backendUri);
      if (backendDecoded is Map<String, dynamic> &&
          backendDecoded['stops'] is List) {
        final stops = <OsmBusStopModel>[];
        for (final raw in (backendDecoded['stops'] as List)) {
          if (raw is! Map<String, dynamic>) continue;
          final id = (raw['id'] as num?)?.toInt() ?? 0;
          final lat = (raw['lat'] as num?)?.toDouble();
          final lon = (raw['lng'] as num?)?.toDouble();
          if (id == 0 || lat == null || lon == null) continue;
          final name = (raw['name'] ?? 'Bus Stop').toString().trim();
          stops.add(
            OsmBusStopModel(
              osmId: id,
              osmType: 'node',
              name: name.isEmpty ? 'Bus Stop' : name,
              latitude: lat,
              longitude: lon,
              stopCategory: 'bus_stop',
              distanceMeters: _distance.as(
                LengthUnit.Meter,
                origin,
                LatLng(lat, lon),
              ),
            ),
          );
        }
        stops.sort(
          (a, b) => (a.distanceMeters ?? 0).compareTo(b.distanceMeters ?? 0),
        );
        if (stops.isNotEmpty) return stops;
      }
    } catch (_) {
      // Fall through to direct Overpass API lookup.
    }

    final query = '''
[out:json][timeout:12];
(
  node["highway"="bus_stop"](around:$radiusMeters,$latitude,$longitude);
  node["public_transport"="platform"](around:$radiusMeters,$latitude,$longitude);
  node["public_transport"="stop_position"](around:$radiusMeters,$latitude,$longitude);
  node["amenity"="bus_station"](around:$radiusMeters,$latitude,$longitude);
  way["amenity"="bus_station"](around:$radiusMeters,$latitude,$longitude);
);
out center tags;
''';

    final decoded = await _apiClient.postFormJson(
      Uri.parse(ApiConstants.overpassEndpoint),
      {'data': query},
    );

    if (decoded is! Map<String, dynamic>) {
      throw const OsmApiException('Unexpected Overpass response.');
    }

    final elements = decoded['elements'];
    if (elements is! List) {
      return const [];
    }

    final seenIds = <String>{};
    final stops = <OsmBusStopModel>[];

    for (final raw in elements) {
      if (raw is! Map<String, dynamic>) continue;
      final type = raw['type']?.toString() ?? 'node';
      final id = (raw['id'] as num?)?.toInt() ?? 0;
      final uniqueKey = '$type/$id';
      if (id == 0 || !seenIds.add(uniqueKey)) continue;

      final center = raw['center'];
      final lat = (raw['lat'] as num?)?.toDouble() ??
          (center is Map ? (center['lat'] as num?)?.toDouble() : null);
      final lon = (raw['lon'] as num?)?.toDouble() ??
          (center is Map ? (center['lon'] as num?)?.toDouble() : null);
      if (lat == null || lon == null) continue;

      final rawTags = raw['tags'];
      final tags = <String, String>{};
      if (rawTags is Map) {
        for (final entry in rawTags.entries) {
          tags[entry.key.toString()] = entry.value.toString();
        }
      }

      final category = _resolveCategory(tags);
      final name = (tags['name'] ?? tags['name:en'] ?? tags['ref'] ?? '').trim();
      final displayName = name.isNotEmpty
          ? name
          : (category == 'bus_station' ? 'Bus Station' : 'Bus Stop');

      final meters = _distance.as(LengthUnit.Meter, origin, LatLng(lat, lon));

      stops.add(
        OsmBusStopModel(
          osmId: id,
          osmType: type,
          name: displayName,
          latitude: lat,
          longitude: lon,
          stopCategory: category,
          tags: tags,
          distanceMeters: meters,
        ),
      );
    }

    stops.sort(
      (a, b) => (a.distanceMeters ?? 0).compareTo(b.distanceMeters ?? 0),
    );
    return stops;
  }

  String _resolveCategory(Map<String, String> tags) {
    if (tags['amenity'] == 'bus_station') return 'bus_station';
    if (tags['public_transport'] == 'platform') return 'platform';
    if (tags['public_transport'] == 'stop_position') return 'stop_position';
    return 'bus_stop';
  }
}
