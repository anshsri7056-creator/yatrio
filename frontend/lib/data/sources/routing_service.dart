import 'package:latlong2/latlong.dart';

import '../../core/constants/api_constants.dart';
import '../../core/errors/osm_exceptions.dart';
import '../../core/network/api_client.dart';
import '../models/route_model.dart';

/// Dynamic route generator backed by a configurable OSRM server.
class RoutingService {
  RoutingService({
    ApiClient? apiClient,
    this.baseUrl = ApiConstants.osrmBaseUrl,
  }) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;
  final String baseUrl;

  Future<OsmRouteModel> calculateRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    final coords =
        '${origin.longitude},${origin.latitude};${destination.longitude},${destination.latitude}';
    final uri = Uri.parse('$baseUrl/route/v1/driving/$coords').replace(
      queryParameters: const {
        'overview': 'full',
        'geometries': 'geojson',
        'steps': 'false',
      },
    );

    final decoded = await _apiClient.getJson(uri);
    if (decoded is! Map<String, dynamic>) {
      throw const OsmApiException('Unexpected OSRM response.');
    }

    final code = decoded['code']?.toString();
    if (code != 'Ok') {
      throw OsmApiException(
        decoded['message']?.toString() ?? 'No drivable route found ($code).',
      );
    }

    final routes = decoded['routes'];
    if (routes is! List || routes.isEmpty || routes.first is! Map<String, dynamic>) {
      throw const OsmApiException('OSRM returned no routes.');
    }

    final primary = routes.first as Map<String, dynamic>;
    final geometry = primary['geometry'];
    final points = <LatLng>[];
    if (geometry is Map<String, dynamic>) {
      final rawCoords = geometry['coordinates'];
      if (rawCoords is List) {
        for (final coord in rawCoords) {
          if (coord is List && coord.length >= 2) {
            final lon = (coord[0] as num).toDouble();
            final lat = (coord[1] as num).toDouble();
            points.add(LatLng(lat, lon));
          }
        }
      }
    }

    if (points.isEmpty) {
      throw const OsmApiException('Route geometry was empty.');
    }

    final legs = primary['legs'];
    String summary = '';
    if (legs is List && legs.isNotEmpty && legs.first is Map<String, dynamic>) {
      summary = (legs.first as Map<String, dynamic>)['summary']?.toString() ?? '';
    }

    return OsmRouteModel(
      origin: origin,
      destination: destination,
      polylinePoints: points,
      distanceMeters: (primary['distance'] as num?)?.toDouble() ?? 0.0,
      durationSeconds: (primary['duration'] as num?)?.toDouble() ?? 0.0,
      summary: summary,
      fetchedAt: DateTime.now(),
    );
  }
}
