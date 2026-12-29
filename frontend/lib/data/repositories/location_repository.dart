import 'package:latlong2/latlong.dart';

import '../../core/errors/osm_exceptions.dart';
import '../models/location_model.dart';
import '../sources/connectivity_service.dart';
import '../sources/geocoding_service.dart';
import '../sources/gps_location_service.dart';
import '../sources/offline_cache_service.dart';

/// Coordinates GPS detection, Nominatim geocoding, and SQLite offline caching.
class LocationRepository {
  LocationRepository({
    GpsLocationService? gpsService,
    GeocodingService? geocodingService,
    OfflineCacheService? cacheService,
    ConnectivityService? connectivityService,
  })  : _gpsService = gpsService ?? const GpsLocationService(),
        _geocodingService = geocodingService ?? GeocodingService(),
        _cacheService = cacheService ?? OfflineCacheService(),
        _connectivityService = connectivityService ?? ConnectivityService();

  final GpsLocationService _gpsService;
  final GeocodingService _geocodingService;
  final OfflineCacheService _cacheService;
  final ConnectivityService _connectivityService;

  Future<LatLng> getCurrentPosition() => _gpsService.getCurrentPosition();

  Stream<LatLng> watchPosition({int distanceFilterMeters = 10}) =>
      _gpsService.watchPosition(distanceFilterMeters: distanceFilterMeters);

  Future<bool> isOnline() => _connectivityService.isOnline();

  Stream<bool> get onConnectivityChanged =>
      _connectivityService.onConnectivityChanged;

  Future<List<LocationModel>> searchPlaces(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final online = await _connectivityService.isOnline();
    if (!online) {
      final cached = await _cacheService.getCachedSearchResults(trimmed);
      if (cached.isNotEmpty) return cached;
      throw const OsmNetworkException(
        'You are offline and no cached results exist for this search.',
      );
    }

    try {
      final results = await _geocodingService.searchPlaces(trimmed);
      if (results.isNotEmpty) {
        await _cacheService.saveSearchResults(trimmed, results);
      }
      return results;
    } on OsmNetworkException {
      final cached = await _cacheService.getCachedSearchResults(trimmed);
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  Future<LocationModel?> reverseGeocode(double latitude, double longitude) async {
    if (!await _connectivityService.isOnline()) return null;
    try {
      return await _geocodingService.reverseGeocode(latitude, longitude);
    } catch (_) {
      return null;
    }
  }

  Future<List<LocationModel>> getRecentSearches() =>
      _cacheService.getRecentSearches();
}
