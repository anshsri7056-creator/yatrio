/// SQLite table and column constants for the offline GTFS database (`transit.db`).
abstract final class DatabaseConstants {
  static const String dbFileName = 'transit.db';
  static const String assetDbPath = 'assets/database/transit.db';
  static const String assetDbGzPath = 'assets/database/transit.db.gz';
  static const String gtfsZipAssetPath = 'assets/gtfs/staticData.zip';
  static const int schemaVersion = 3;
  static const String expectedFeedVersion = 'v32';
  static const int expectedMinTripsForFullImport = 50000;

  static const String statusImporting = 'importing';
  static const String statusReady = 'ready';
  static const String statusFailed = 'failed';

  static const String tableAgencies = 'agencies';
  static const String tableRoutes = 'routes';
  static const String tableStops = 'stops';
  static const String tableTrips = 'trips';
  static const String tableStopTimes = 'stop_times';
  static const String tableShapes = 'shapes';
  static const String tableServiceCalendar = 'service_calendar';
  static const String tableCalendarDates = 'calendar_dates';
  static const String tableFavouriteRoutes = 'favourite_routes';
  static const String tableDatasetMetadata = 'dataset_metadata';
}
