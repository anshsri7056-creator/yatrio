import 'package:sqlite3/sqlite3.dart';

/// Creates the relational GTFS SQLite schema and post-import query indexes.
class DatabaseBuilder {
  static void createSchema(Database db) {
    db.execute('PRAGMA journal_mode = OFF;');
    db.execute('PRAGMA synchronous = OFF;');
    db.execute('PRAGMA temp_store = MEMORY;');
    db.execute('PRAGMA foreign_keys = OFF;');

    db.execute('''
      CREATE TABLE agencies (
        agency_id TEXT PRIMARY KEY,
        agency_name TEXT NOT NULL,
        agency_url TEXT NOT NULL,
        agency_timezone TEXT NOT NULL
      );
    ''');

    db.execute('''
      CREATE TABLE routes (
        route_id TEXT PRIMARY KEY,
        agency_id TEXT NOT NULL,
        route_short_name TEXT NOT NULL,
        route_long_name TEXT NOT NULL,
        route_desc TEXT NOT NULL DEFAULT '',
        route_type INTEGER NOT NULL DEFAULT 3,
        FOREIGN KEY (agency_id) REFERENCES agencies(agency_id)
      );
    ''');

    db.execute('''
      CREATE TABLE stops (
        stop_id TEXT PRIMARY KEY,
        stop_code TEXT NOT NULL DEFAULT '',
        stop_name TEXT NOT NULL,
        stop_lat REAL NOT NULL,
        stop_lon REAL NOT NULL
      );
    ''');

    db.execute('''
      CREATE TABLE service_calendar (
        service_id TEXT PRIMARY KEY,
        monday INTEGER NOT NULL,
        tuesday INTEGER NOT NULL,
        wednesday INTEGER NOT NULL,
        thursday INTEGER NOT NULL,
        friday INTEGER NOT NULL,
        saturday INTEGER NOT NULL,
        sunday INTEGER NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL
      );
    ''');

    db.execute('''
      CREATE TABLE calendar_dates (
        service_id TEXT NOT NULL,
        date TEXT NOT NULL,
        exception_type INTEGER NOT NULL,
        PRIMARY KEY (service_id, date)
      );
    ''');

    db.execute('''
      CREATE TABLE trips (
        trip_id TEXT PRIMARY KEY,
        route_id TEXT NOT NULL,
        service_id TEXT NOT NULL,
        trip_headsign TEXT NOT NULL DEFAULT '',
        direction_id INTEGER NOT NULL DEFAULT 0,
        shape_id TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (route_id) REFERENCES routes(route_id),
        FOREIGN KEY (service_id) REFERENCES service_calendar(service_id)
      );
    ''');

    db.execute('''
      CREATE TABLE stop_times (
        trip_id TEXT NOT NULL,
        arrival_time TEXT NOT NULL,
        departure_time TEXT NOT NULL,
        arrival_seconds INTEGER NOT NULL,
        departure_seconds INTEGER NOT NULL,
        stop_id TEXT NOT NULL,
        stop_sequence INTEGER NOT NULL,
        PRIMARY KEY (trip_id, stop_sequence),
        FOREIGN KEY (trip_id) REFERENCES trips(trip_id),
        FOREIGN KEY (stop_id) REFERENCES stops(stop_id)
      );
    ''');

    db.execute('''
      CREATE TABLE shapes (
        shape_id TEXT NOT NULL,
        shape_pt_lat REAL NOT NULL,
        shape_pt_lon REAL NOT NULL,
        shape_pt_sequence INTEGER NOT NULL,
        shape_dist_traveled REAL NOT NULL DEFAULT 0,
        PRIMARY KEY (shape_id, shape_pt_sequence)
      );
    ''');

    db.execute('''
      CREATE TABLE favourite_routes (
        route_id TEXT PRIMARY KEY REFERENCES routes(route_id) ON DELETE CASCADE,
        route_short_name TEXT NOT NULL,
        route_long_name TEXT NOT NULL,
        created_at TEXT NOT NULL
      );
    ''');

    db.execute('''
      CREATE TABLE dataset_metadata (
        dataset_id TEXT PRIMARY KEY,
        city_name TEXT NOT NULL,
        country_name TEXT NOT NULL DEFAULT 'India',
        is_default INTEGER NOT NULL DEFAULT 1,
        feed_version TEXT NOT NULL DEFAULT '',
        feed_start_date TEXT NOT NULL DEFAULT '',
        feed_end_date TEXT NOT NULL DEFAULT '',
        imported_at TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL DEFAULT 'pending'
      );
    ''');

    db.execute('PRAGMA user_version = 3;');
  }

  /// Builds only non-redundant indexes *after* bulk inserts for speed & compact size.
  static void createIndexes(Database db) {
    db.execute('CREATE INDEX idx_routes_short_name ON routes(route_short_name);');
    db.execute('CREATE INDEX idx_routes_long_name ON routes(route_long_name);');
    db.execute('CREATE INDEX idx_stops_name_nocase ON stops(stop_name COLLATE NOCASE);');
    db.execute('CREATE INDEX idx_stops_lat_lon ON stops(stop_lat, stop_lon);');
    db.execute('CREATE INDEX idx_trips_route_id ON trips(route_id);');
    db.execute('CREATE INDEX idx_trips_service_id ON trips(service_id);');
    db.execute('CREATE INDEX idx_trips_shape_id ON trips(shape_id);');
    db.execute(
      'CREATE INDEX idx_stop_times_stop_trip ON stop_times(stop_id, trip_id, stop_sequence);',
    );
  }
}
