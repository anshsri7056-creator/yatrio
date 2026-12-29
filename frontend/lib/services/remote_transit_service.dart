import 'dart:convert';
import 'dart:ui';

import 'package:http/http.dart' as http;

import '../core/constants/api_constants.dart';
import '../data/models/bus_route.dart';
import '../data/models/bus_stop.dart';
import '../data/models/city.dart';

/// Fetches live transit catalog data (cities, stops, routes) from the Yatrio
/// Go backend (`/api/v1/...`), with bounded timeouts for offline fallback.
class RemoteTransitService {
  RemoteTransitService({
    http.Client? httpClient,
    this.baseUrl = ApiConstants.backendBaseUrl,
  }) : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;
  final String baseUrl;

  Future<List<City>> fetchCities() async {
    final uri = Uri.parse('$baseUrl/api/v1/cities');
    final res = await _httpClient
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(ApiConstants.connectTimeout);
    if (res.statusCode != 200) {
      throw Exception('Failed to fetch cities (HTTP ${res.statusCode})');
    }
    final map = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (map['cities'] as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(
          (c) => City(
            id: c['id']?.toString() ?? '',
            name: c['name']?.toString() ?? '',
            state: c['state']?.toString() ?? '',
            isAvailable: c['isAvailable'] == true,
            subtitle: c['subtitle']?.toString(),
          ),
        )
        .toList(growable: false);
  }

  Future<List<BusStop>> searchStops({
    String cityId = 'delhi',
    String query = '',
  }) async {
    final uri = Uri.parse('$baseUrl/api/v1/stops').replace(
      queryParameters: {
        'cityId': cityId,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    final res = await _httpClient
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(ApiConstants.connectTimeout);
    if (res.statusCode != 200) {
      throw Exception('Failed to fetch stops (HTTP ${res.statusCode})');
    }
    final map = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (map['stops'] as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(
          (s) => BusStop(
            id: s['id']?.toString() ?? '',
            name: s['name']?.toString() ?? '',
            area: s['area']?.toString() ?? '',
            mapPoint: _parseOffset(s['mapPoint']),
            distanceFromUserKm:
                (s['distanceFromUserKm'] as num?)?.toDouble() ?? 0.0,
            isLandmark: s['isLandmark'] == true,
          ),
        )
        .toList(growable: false);
  }

  Future<List<BusRoute>> searchRoutes({
    String cityId = 'delhi',
    String destination = '',
  }) async {
    final uri = Uri.parse('$baseUrl/api/v1/routes').replace(
      queryParameters: {
        'cityId': cityId,
        if (destination.trim().isNotEmpty) 'destination': destination.trim(),
      },
    );
    final res = await _httpClient
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(ApiConstants.connectTimeout);
    if (res.statusCode != 200) {
      throw Exception('Failed to fetch routes (HTTP ${res.statusCode})');
    }
    final map = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (map['routes'] as List<dynamic>? ?? const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(
          (r) => BusRoute(
            id: r['id']?.toString() ?? '',
            busNumber: r['busNumber']?.toString() ?? '',
            durationMinutes: (r['durationMinutes'] as num?)?.toInt() ?? 0,
            boardingStopId: r['boardingStopId']?.toString() ?? '',
            boardingStopName: r['boardingStopName']?.toString() ?? '',
            destinationStopId: r['destinationStopId']?.toString() ?? '',
            destinationStopName: r['destinationStopName']?.toString() ?? '',
            stopCount: (r['stopCount'] as num?)?.toInt() ?? 0,
            walkingDistanceKm:
                (r['walkingDistanceKm'] as num?)?.toDouble() ?? 0.0,
            keyStopNames: (r['keyStopNames'] as List<dynamic>? ?? const [])
                .map((e) => e.toString())
                .toList(growable: false),
            allStopNames: (r['allStopNames'] as List<dynamic>? ?? const [])
                .map((e) => e.toString())
                .toList(growable: false),
            polylinePoints: (r['polylinePoints'] as List<dynamic>? ?? const [])
                .map(_parseOffset)
                .toList(growable: false),
            sampleDepartures:
                (r['sampleDepartures'] as List<dynamic>? ?? const [])
                    .map((e) => e.toString())
                    .toList(growable: false),
            frequencyText: r['frequencyText']?.toString() ?? '',
            operatingHours: r['operatingHours']?.toString() ?? '',
          ),
        )
        .toList(growable: false);
  }

  static Offset _parseOffset(dynamic raw) {
    if (raw is! Map<String, dynamic>) {
      return Offset.zero;
    }
    return Offset(
      (raw['x'] as num?)?.toDouble() ?? 0.0,
      (raw['y'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
