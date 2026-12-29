import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:yatrio/core/constants/api_constants.dart';
import 'package:yatrio/core/network/api_client.dart';
import 'package:yatrio/data/sources/geocoding_service.dart';
import 'package:yatrio/data/sources/overpass_service.dart';
import 'package:yatrio/models/navigation_model.dart';
import 'package:yatrio/services/backend_navigation_service.dart';
import 'package:yatrio/services/favourite_service.dart';

void main() {
  group('Deployed Railway Backend Endpoints', () {
    test('ApiConstants.backendBaseUrl and FavouriteService target Railway URL', () {
      expect(
        ApiConstants.backendBaseUrl,
        'https://yatrio-api-production.up.railway.app',
      );
      expect(
        FavouriteService.defaultBackendUrl,
        'https://yatrio-api-production.up.railway.app',
      );
    });

    test('GeocodingService calls /api/v1/osm/places on Railway backend', () async {
      Uri? capturedUri;
      final client = MockClient((req) async {
        capturedUri = req.url;
        return http.Response(
          jsonEncode({
            'places': [
              {
                'placeId': 1,
                'displayName': 'Kashmere Gate, Delhi',
                'lat': 28.6675,
                'lng': 77.2282,
                'type': 'bus_station',
              }
            ],
          }),
          200,
        );
      });

      final geo = GeocodingService(apiClient: ApiClient(client: client));
      final results = await geo.searchPlaces('Kashmere Gate');

      expect(capturedUri.toString(), contains('https://yatrio-api-production.up.railway.app/api/v1/osm/places'));
      expect(results.length, 1);
      expect(results.first.shortName, 'Kashmere Gate');
    });

    test('OverpassService calls /api/v1/osm/stops/nearby on Railway backend', () async {
      Uri? capturedUri;
      final client = MockClient((req) async {
        capturedUri = req.url;
        return http.Response(
          jsonEncode({
            'stops': [
              {
                'id': 101,
                'name': 'Kashmere Gate ISBT',
                'lat': 28.6675,
                'lng': 77.2282,
              }
            ],
          }),
          200,
        );
      });

      final overpass = OverpassService(apiClient: ApiClient(client: client));
      final stops = await overpass.fetchNearbyBusStops(
        latitude: 28.6675,
        longitude: 77.2282,
      );

      expect(capturedUri.toString(), contains('https://yatrio-api-production.up.railway.app/api/v1/osm/stops/nearby'));
      expect(stops.length, 1);
      expect(stops.first.name, 'Kashmere Gate ISBT');
    });

    test('BackendNavigationService calls /api/v1/navigation/sessions on Railway backend', () async {
      Uri? capturedUri;
      final client = MockClient((req) async {
        capturedUri = req.url;
        return http.Response(jsonEncode({'id': 'nav_123'}), 201);
      });

      final navSvc = BackendNavigationService(client: client);
      final sessionId = await navSvc.startSession(
        bearerToken: 'jwt_token',
        originName: 'Rohini Sec 22',
        originLat: 28.7179,
        originLon: 77.0639,
        destinationName: 'Kashmere Gate',
        destinationLat: 28.6675,
        destinationLon: 77.2282,
        mode: NavigationMode.demo,
        stops: const [],
      );

      expect(capturedUri.toString(), 'https://yatrio-api-production.up.railway.app/api/v1/navigation/sessions');
      expect(sessionId, 'nav_123');
    });
  });
}
