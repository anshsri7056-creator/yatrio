import '../../core/constants/api_constants.dart';
import '../../core/errors/osm_exceptions.dart';
import '../models/osm_bus_stop_model.dart';
import '../sources/connectivity_service.dart';
import '../sources/offline_cache_service.dart';
import '../sources/overpass_service.dart';

/// Coordinates Overpass nearby bus stop discovery with SQLite offline caching.
class BusStopRepository {
  BusStopRepository({
    OverpassService? overpassService,
    OfflineCacheService? cacheService,
    ConnectivityService? connectivityService,
  })  : _overpassService = overpassService ?? OverpassService(),
        _cacheService = cacheService ?? OfflineCacheService(),
        _connectivityService = connectivityService ?? ConnectivityService();

  final OverpassService _overpassService;
  final OfflineCacheService _cacheService;
  final ConnectivityService _connectivityService;

  Future<List<OsmBusStopModel>> getNearbyBusStops({
    required double latitude,
    required double longitude,
    int radiusMeters = ApiConstants.defaultBusStopRadiusMeters,
  }) async {
    final online = await _connectivityService.isOnline();
    if (!online) {
      final cached = await _cacheService.getCachedBusStops(latitude, longitude);
      if (cached.isNotEmpty) return cached;
      throw const OsmNetworkException(
        'You are offline and no nearby bus stops are cached for this area.',
      );
    }

    try {
      final stops = await _overpassService.fetchNearbyBusStops(
        latitude: latitude,
        longitude: longitude,
        radiusMeters: radiusMeters,
      );
      if (stops.isNotEmpty) {
        await _cacheService.saveBusStops(latitude, longitude, stops);
      }
      return stops;
    } on OsmException {
      final cached = await _cacheService.getCachedBusStops(latitude, longitude);
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }
}
