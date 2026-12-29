import '../../core/constants/api_constants.dart';
import '../../core/errors/osm_exceptions.dart';
import '../../core/network/api_client.dart';
import '../models/location_model.dart';

/// Nominatim geocoding and reverse-geocoding client.
class GeocodingService {
  GeocodingService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  /// Searches OpenStreetMap places via the deployed Railway backend (`/api/v1/osm/places`)
  /// with fallback to direct Nominatim `/search`.
  Future<List<LocationModel>> searchPlaces(
    String query, {
    int limit = 8,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    try {
      final backendUri = Uri.parse('${ApiConstants.backendBaseUrl}/api/v1/osm/places')
          .replace(queryParameters: {'q': trimmed, 'city': 'Delhi'});
      final backendDecoded = await _apiClient.getJson(backendUri);
      if (backendDecoded is Map<String, dynamic> &&
          backendDecoded['places'] is List) {
        final places = (backendDecoded['places'] as List)
            .whereType<Map<String, dynamic>>()
            .map(
              (p) => LocationModel(
                displayName: (p['displayName'] ?? '').toString(),
                shortName: ((p['displayName'] ?? '').toString())
                    .split(',')
                    .first
                    .trim(),
                latitude: (p['lat'] as num?)?.toDouble() ?? 0.0,
                longitude: (p['lng'] as num?)?.toDouble() ?? 0.0,
                osmType: (p['type'] ?? '').toString(),
                osmId: (p['placeId'] as num?)?.toInt() ?? 0,
              ),
            )
            .where((loc) => loc.latitude != 0.0 || loc.longitude != 0.0)
            .take(limit)
            .toList(growable: false);
        if (places.isNotEmpty) return places;
      }
    } catch (_) {
      // Fall through to direct Nominatim lookup.
    }

    final uri = Uri.parse(ApiConstants.nominatimSearchEndpoint).replace(
      queryParameters: {
        'q': trimmed,
        'format': 'jsonv2',
        'addressdetails': '1',
        'limit': limit.toString(),
      },
    );

    final decoded = await _apiClient.getJson(uri);
    if (decoded is! List) {
      throw const OsmApiException('Unexpected Nominatim search response.');
    }

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(LocationModel.fromNominatimJson)
        .where((loc) => loc.latitude != 0.0 || loc.longitude != 0.0)
        .toList(growable: false);
  }

  /// Converts coordinates into a readable address via Nominatim `/reverse`.
  Future<LocationModel> reverseGeocode(double latitude, double longitude) async {
    final uri = Uri.parse(ApiConstants.nominatimReverseEndpoint).replace(
      queryParameters: {
        'lat': latitude.toString(),
        'lon': longitude.toString(),
        'format': 'jsonv2',
        'addressdetails': '1',
      },
    );

    final decoded = await _apiClient.getJson(uri);
    if (decoded is! Map<String, dynamic>) {
      throw const OsmApiException('Unexpected Nominatim reverse response.');
    }
    if (decoded.containsKey('error')) {
      throw OsmApiException(decoded['error'].toString());
    }

    return LocationModel.fromNominatimJson(decoded);
  }
}
