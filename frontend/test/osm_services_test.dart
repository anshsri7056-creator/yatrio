import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:yatrio/core/errors/osm_exceptions.dart';
import 'package:yatrio/core/network/api_client.dart';
import 'package:yatrio/data/models/location_model.dart';
import 'package:yatrio/data/models/route_model.dart';
import 'package:yatrio/data/repositories/location_repository.dart';
import 'package:yatrio/data/repositories/route_repository.dart';
import 'package:yatrio/data/sources/connectivity_service.dart';
import 'package:yatrio/data/sources/geocoding_service.dart';
import 'package:yatrio/data/sources/offline_cache_service.dart';
import 'package:yatrio/data/sources/overpass_service.dart';
import 'package:yatrio/data/sources/routing_service.dart';

class _FakeConnectivityService extends ConnectivityService {
  _FakeConnectivityService(this.online);

  final bool online;

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> get onConnectivityChanged => Stream.value(online);
}

class _InMemoryCacheService extends OfflineCacheService {
  final Map<String, List<LocationModel>> searches = {};
  final Map<String, OsmRouteModel> routes = {};

  @override
  Future<void> saveSearchResults(String query, List<LocationModel> results) async {
    searches[query.trim().toLowerCase()] = results
        .map((r) => r.copyWith(isCached: true))
        .toList(growable: false);
  }

  @override
  Future<List<LocationModel>> getCachedSearchResults(String query) async {
    return searches[query.trim().toLowerCase()] ?? const [];
  }

  @override
  Future<void> saveRoute(OsmRouteModel route) async {
    final key = '${route.origin.latitude},${route.origin.longitude}->'
        '${route.destination.latitude},${route.destination.longitude}';
    routes[key] = route.copyWith(isCached: true);
  }

  @override
  Future<OsmRouteModel?> getCachedRoute(
    double oLat,
    double oLng,
    double dLat,
    double dLng,
  ) async {
    return routes['$oLat,$oLng->$dLat,$dLng'];
  }
}

void main() {
  group('GeocodingService (Nominatim)', () {
    test('searchPlaces parses Nominatim JSON results', () async {
      final client = MockClient((request) async {
        expect(request.headers['User-Agent'], isNotEmpty);
        return http.Response(
          jsonEncode([
            {
              'osm_type': 'node',
              'osm_id': 12345,
              'lat': '28.6139',
              'lon': '77.2090',
              'name': 'India Gate',
              'display_name': 'India Gate, Kartavya Path, New Delhi, India',
            },
          ]),
          200,
        );
      });

      final service = GeocodingService(apiClient: ApiClient(client: client));
      final results = await service.searchPlaces('India Gate');

      expect(results, hasLength(1));
      expect(results.first.shortName, 'India Gate');
      expect(results.first.latitude, closeTo(28.6139, 0.0001));
      expect(results.first.longitude, closeTo(77.2090, 0.0001));
    });

    test('reverseGeocode parses readable address', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'osm_type': 'way',
            'osm_id': 99,
            'lat': '19.0760',
            'lon': '72.8777',
            'name': 'Bandra Kurla Complex',
            'display_name': 'Bandra Kurla Complex, Mumbai, Maharashtra, India',
          }),
          200,
        );
      });

      final service = GeocodingService(apiClient: ApiClient(client: client));
      final loc = await service.reverseGeocode(19.0760, 72.8777);
      expect(loc.shortName, 'Bandra Kurla Complex');
    });

    test('throws OsmRateLimitException on HTTP 429', () async {
      final client = MockClient((_) async => http.Response('Too Many Requests', 429));
      final service = GeocodingService(apiClient: ApiClient(client: client));

      expect(
        () => service.searchPlaces('Delhi'),
        throwsA(isA<OsmRateLimitException>()),
      );
    });
  });

  group('RoutingService (OSRM)', () {
    test('calculateRoute decodes GeoJSON polyline, distance, and duration', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'code': 'Ok',
            'routes': [
              {
                'distance': 4200.5,
                'duration': 610.0,
                'legs': [
                  {'summary': 'Link Road'},
                ],
                'geometry': {
                  'type': 'LineString',
                  'coordinates': [
                    [77.2090, 28.6139],
                    [77.2150, 28.6200],
                    [77.2200, 28.6280],
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final service = RoutingService(apiClient: ApiClient(client: client));
      final route = await service.calculateRoute(
        origin: const LatLng(28.6139, 77.2090),
        destination: const LatLng(28.6280, 77.2200),
      );

      expect(route.polylinePoints, hasLength(3));
      expect(route.distanceMeters, closeTo(4200.5, 0.1));
      expect(route.durationMinutes, 11);
      expect(route.summary, 'Link Road');
    });

    test('throws OsmApiException when OSRM returns non-Ok code', () async {
      final client = MockClient(
        (_) async => http.Response(jsonEncode({'code': 'NoRoute'}), 200),
      );
      final service = RoutingService(apiClient: ApiClient(client: client));

      expect(
        () => service.calculateRoute(
          origin: const LatLng(0, 0),
          destination: const LatLng(1, 1),
        ),
        throwsA(isA<OsmApiException>()),
      );
    });
  });

  group('OverpassService', () {
    test('parses, deduplicates, and sorts bus stops by distance', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'elements': [
              {
                'type': 'node',
                'id': 1,
                'lat': 28.6200,
                'lon': 77.2150,
                'tags': {'highway': 'bus_stop', 'name': 'Far Stop'},
              },
              {
                'type': 'node',
                'id': 2,
                'lat': 28.6145,
                'lon': 77.2095,
                'tags': {'amenity': 'bus_station', 'name': 'Central Terminal'},
              },
              {
                'type': 'node',
                'id': 2,
                'lat': 28.6145,
                'lon': 77.2095,
                'tags': {'amenity': 'bus_station', 'name': 'Central Terminal'},
              },
            ],
          }),
          200,
        );
      });

      final service = OverpassService(apiClient: ApiClient(client: client));
      final stops = await service.fetchNearbyBusStops(
        latitude: 28.6139,
        longitude: 77.2090,
      );

      expect(stops, hasLength(2));
      expect(stops.first.name, 'Central Terminal');
      expect(stops.first.isStation, isTrue);
      expect(stops.last.name, 'Far Stop');
    });
  });

  group('Offline Repository Caching', () {
    test('LocationRepository returns cached search when offline', () async {
      final cache = _InMemoryCacheService();
      await cache.saveSearchResults('Connaught', [
        const LocationModel(
          displayName: 'Connaught Place, New Delhi',
          shortName: 'Connaught Place',
          latitude: 28.6315,
          longitude: 77.2167,
        ),
      ]);

      final repo = LocationRepository(
        cacheService: cache,
        connectivityService: _FakeConnectivityService(false),
      );

      final cached = await repo.searchPlaces('Connaught');
      expect(cached, hasLength(1));
      expect(cached.first.isCached, isTrue);
    });

    test('RouteRepository throws OsmNetworkException when offline and uncached', () async {
      final repo = RouteRepository(
        cacheService: _InMemoryCacheService(),
        connectivityService: _FakeConnectivityService(false),
      );

      expect(
        () => repo.getRoute(
          origin: const LatLng(28.6139, 77.2090),
          destination: const LatLng(28.6315, 77.2167),
        ),
        throwsA(isA<OsmNetworkException>()),
      );
    });
  });
}
