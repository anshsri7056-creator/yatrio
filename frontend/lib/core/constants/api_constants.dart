/// Centralized OpenStreetMap, Nominatim, OSRM, and Overpass configuration.
abstract final class ApiConstants {
  /// Valid application-identifying User-Agent required by OSM/Nominatim/Overpass policies.
  static const String userAgent = String.fromEnvironment(
    'YATRIO_USER_AGENT',
    defaultValue: 'YatrioTransitApp/1.0 (https://yatrio.local; contact@yatrio.local)',
  );

  /// OpenStreetMap standard tile server.
  static const String osmTileUrlTemplate =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String osmPackageName = 'com.example.yatrio';

  /// Nominatim geocoding endpoints.
  static const String nominatimBaseUrl = 'https://nominatim.openstreetmap.org';
  static const String nominatimSearchEndpoint = '$nominatimBaseUrl/search';
  static const String nominatimReverseEndpoint = '$nominatimBaseUrl/reverse';

  /// Configurable OSRM routing base URL (allows swapping to a self-hosted instance).
  static const String osrmBaseUrl = String.fromEnvironment(
    'OSRM_BASE_URL',
    defaultValue: 'https://router.project-osrm.org',
  );
  static const String osrmDrivingRouteEndpoint = '$osrmBaseUrl/route/v1/driving';

  /// Overpass API interpreter endpoint.
  static const String overpassEndpoint = String.fromEnvironment(
    'OVERPASS_URL',
    defaultValue: 'https://overpass-api.de/api/interpreter',
  );

  /// Yatrio Go backend base URL (deployed on Railway; override via --dart-define=YATRIO_BACKEND_URL).
  static const String backendBaseUrl = String.fromEnvironment(
    'YATRIO_BACKEND_URL',
    defaultValue: 'https://yatrio-api-production.up.railway.app',
  );

  /// Request timeouts & throttling.
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration overpassTimeout = Duration(seconds: 15);
  static const Duration searchDebounce = Duration(milliseconds: 500);
  static const int maxRetries = 1;
  static const int defaultBusStopRadiusMeters = 1200;
  static const int maxCachedTiles = 350;
}
