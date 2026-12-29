import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yatrio/core/errors/osm_exceptions.dart';
import 'package:yatrio/data/models/app_user.dart';
import 'package:yatrio/data/models/location_model.dart';
import 'package:yatrio/data/models/route_model.dart';
import 'package:yatrio/data/repositories/location_repository.dart';
import 'package:yatrio/data/repositories/route_repository.dart';
import 'package:yatrio/state/app_state.dart';
import 'package:yatrio/state/location_provider.dart';
import 'package:yatrio/state/route_provider.dart';

class _FailingLocationRepo extends LocationRepository {
  @override
  Future<bool> isOnline() async => false;

  @override
  Stream<bool> get onConnectivityChanged => const Stream.empty();

  @override
  Future<List<LocationModel>> getRecentSearches() async => const [];

  @override
  Future<List<LocationModel>> searchPlaces(String query) async {
    throw const OsmNetworkException('Simulated offline state');
  }
}

class _FailingRouteRepo extends RouteRepository {
  @override
  Future<OsmRouteModel> getRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    throw const OsmNetworkException('Simulated OSRM offline state');
  }
}

void main() {
  group('Silent Background Static-Data Fallback & Auth Token Persistence', () {
    test('LocationProvider silently falls back to static Delhi stops on live error', () async {
      final loc = LocationProvider(repository: _FailingLocationRepo());
      final results = await loc.searchPlacesNow('Kashmere');

      expect(loc.searchError, isNull);
      expect(results, isNotEmpty);
      expect(results.first.shortName, contains('Kashmere'));
    });

    test('RouteProvider silently falls back to static Delhi route on live error', () async {
      final routeProvider = RouteProvider(routeRepository: _FailingRouteRepo());
      await routeProvider.calculateRoute(
        origin: const LatLng(28.7179, 77.0639),
        destination: const LatLng(28.6675, 77.2282),
      );

      expect(routeProvider.routeError, isNull);
      expect(routeProvider.activeRoute, isNotNull);
      expect(routeProvider.activeRoute!.polylinePoints.length, greaterThanOrEqualTo(2));
    });

    test('AppState persists and clears backend JWT tokens', () async {
      SharedPreferences.setMockInitialValues({});
      final appState = AppState();
      await appState.initialize();

      await appState.setAuthenticatedUser(
        const AppUser(
          id: 'uid_1',
          name: 'Vipul',
          email: 'vipul@example.com',
          isGuest: false,
          authProvider: 'google.com',
        ),
        accessToken: 'jwt_access_123',
        refreshToken: 'jwt_refresh_456',
      );

      expect(appState.backendAccessToken, 'jwt_access_123');
      expect(appState.backendRefreshToken, 'jwt_refresh_456');

      await appState.signOutDemo();
      expect(appState.backendAccessToken, isNull);
      expect(appState.backendRefreshToken, isNull);
    });
  });
}
