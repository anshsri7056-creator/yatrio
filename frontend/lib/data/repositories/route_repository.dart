import 'package:latlong2/latlong.dart';

import '../../core/errors/osm_exceptions.dart';
import '../models/route_model.dart';
import '../sources/connectivity_service.dart';
import '../sources/offline_cache_service.dart';
import '../sources/routing_service.dart';

/// Coordinates OSRM route calculation with SQLite offline fallback.
class RouteRepository {
  RouteRepository({
    RoutingService? routingService,
    OfflineCacheService? cacheService,
    ConnectivityService? connectivityService,
  })  : _routingService = routingService ?? RoutingService(),
        _cacheService = cacheService ?? OfflineCacheService(),
        _connectivityService = connectivityService ?? ConnectivityService();

  final RoutingService _routingService;
  final OfflineCacheService _cacheService;
  final ConnectivityService _connectivityService;

  Future<OsmRouteModel> getRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    final online = await _connectivityService.isOnline();
    if (!online) {
      final cached = await _cacheService.getCachedRoute(
        origin.latitude,
        origin.longitude,
        destination.latitude,
        destination.longitude,
      );
      if (cached != null) return cached;
      throw const OsmNetworkException(
        'You are offline and this route has not been cached yet.',
      );
    }

    try {
      final route = await _routingService.calculateRoute(
        origin: origin,
        destination: destination,
      );
      await _cacheService.saveRoute(route);
      return route;
    } on OsmNetworkException {
      final cached = await _cacheService.getCachedRoute(
        origin.latitude,
        origin.longitude,
        destination.latitude,
        destination.longitude,
      );
      if (cached != null) return cached;
      rethrow;
    }
  }
}
