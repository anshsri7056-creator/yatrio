import 'package:sqflite/sqflite.dart';

/// Schema & migration helpers for `transit.db` (Delhi GTFS + offline favourites).
abstract final class DatabaseMigrations {
  static Future<void> ensureSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS agencies (
        agency_id TEXT PRIMARY KEY,
        agency_name TEXT NOT NULL,
        agency_url TEXT,
        agency_timezone TEXT NOT NULL DEFAULT 'Asia/Kolkata'
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS routes (
        route_id TEXT PRIMARY KEY,
        agency_id TEXT REFERENCES agencies(agency_id),
        route_short_name TEXT NOT NULL,
        route_long_name TEXT NOT NULL,
        route_desc TEXT,
        route_type INTEGER NOT NULL DEFAULT 3
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS stops (
        stop_id TEXT PRIMARY KEY,
        stop_code TEXT,
        stop_name TEXT NOT NULL,
        stop_lat REAL NOT NULL,
        stop_lon REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS service_calendar (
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
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS calendar_dates (
        service_id TEXT NOT NULL,
        date TEXT NOT NULL,
        exception_type INTEGER NOT NULL,
        PRIMARY KEY (service_id, date)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS trips (
        trip_id TEXT PRIMARY KEY,
        route_id TEXT NOT NULL REFERENCES routes(route_id),
        service_id TEXT NOT NULL REFERENCES service_calendar(service_id),
        trip_headsign TEXT,
        direction_id INTEGER,
        shape_id TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS stop_times (
        trip_id TEXT NOT NULL REFERENCES trips(trip_id),
        arrival_time TEXT NOT NULL,
        departure_time TEXT NOT NULL,
        arrival_seconds INTEGER NOT NULL,
        departure_seconds INTEGER NOT NULL,
        stop_id TEXT NOT NULL REFERENCES stops(stop_id),
        stop_sequence INTEGER NOT NULL,
        PRIMARY KEY (trip_id, stop_sequence)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS shapes (
        shape_id TEXT NOT NULL,
        shape_pt_lat REAL NOT NULL,
        shape_pt_lon REAL NOT NULL,
        shape_pt_sequence INTEGER NOT NULL,
        shape_dist_traveled REAL,
        PRIMARY KEY (shape_id, shape_pt_sequence)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS favourite_routes (
        route_id TEXT PRIMARY KEY REFERENCES routes(route_id) ON DELETE CASCADE,
        route_short_name TEXT NOT NULL,
        route_long_name TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS dataset_metadata (
        dataset_id TEXT PRIMARY KEY,
        city_name TEXT NOT NULL,
        country_name TEXT NOT NULL DEFAULT 'India',
        is_default INTEGER NOT NULL DEFAULT 1,
        feed_version TEXT NOT NULL DEFAULT '',
        feed_start_date TEXT DEFAULT '',
        feed_end_date TEXT DEFAULT '',
        imported_at TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await createIndexes(db);
  }

  /// Idempotent versioned migration for existing `transit.db` installations.
  static Future<void> migrate(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    await ensureSchema(db);
    await db.transaction((txn) async {
      final cols = await _getTableColumns(txn, 'dataset_metadata');

      if (!cols.contains('country_name')) {
        await txn.execute(
          "ALTER TABLE dataset_metadata ADD COLUMN country_name TEXT NOT NULL DEFAULT 'India'",
        );
        if (cols.contains('country')) {
          await txn.execute(
            "UPDATE dataset_metadata SET country_name = COALESCE(NULLIF(country, ''), 'India')",
          );
        }
      }

      if (!cols.contains('is_default')) {
        await txn.execute(
          'ALTER TABLE dataset_metadata ADD COLUMN is_default INTEGER NOT NULL DEFAULT 1',
        );
        if (cols.contains('is_demo')) {
          await txn.execute(
            'UPDATE dataset_metadata SET is_default = COALESCE(is_demo, 1)',
          );
        }
      }

      if (!cols.contains('imported_at')) {
        await txn.execute(
          "ALTER TABLE dataset_metadata ADD COLUMN imported_at TEXT NOT NULL DEFAULT ''",
        );
        if (cols.contains('import_date')) {
          await txn.execute(
            "UPDATE dataset_metadata SET imported_at = COALESCE(import_date, '')",
          );
        }
      }

      if (!cols.contains('status')) {
        await txn.execute(
          "ALTER TABLE dataset_metadata ADD COLUMN status TEXT NOT NULL DEFAULT 'pending'",
        );
        if (cols.contains('import_status')) {
          await txn.execute(
            "UPDATE dataset_metadata SET status = COALESCE(NULLIF(import_status, ''), 'pending')",
          );
        }
      }
    });
    await createIndexes(db);
  }

  static Future<Set<String>> _getTableColumns(
    DatabaseExecutor db,
    String tableName,
  ) async {
    final rows = await db.rawQuery('PRAGMA table_info($tableName)');
    return rows
        .map((r) => r['name']?.toString() ?? '')
        .where((n) => n.isNotEmpty)
        .toSet();
  }

  static Future<void> createIndexes(Database db) async {
    await db.execute('CREATE INDEX IF NOT EXISTS idx_routes_short_name ON routes(route_short_name)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_routes_long_name ON routes(route_long_name)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_stops_name_nocase ON stops(stop_name COLLATE NOCASE)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_stops_lat_lon ON stops(stop_lat, stop_lon)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_trips_route_id ON trips(route_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_trips_service_id ON trips(service_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_trips_shape_id ON trips(shape_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_stop_times_stop_trip ON stop_times(stop_id, trip_id, stop_sequence)');
  }

  static Future<void> ensureCalendarDatesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS calendar_dates (
        service_id TEXT NOT NULL,
        date TEXT NOT NULL,
        exception_type INTEGER NOT NULL,
        PRIMARY KEY (service_id, date)
      )
    ''');
  }

  static Future<bool> verifyIntegrity(Database db) async {
    try {
      final rows = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('agencies','routes','stops','trips','stop_times','service_calendar','shapes','favourite_routes','dataset_metadata')",
      );
      return rows.length == 9;
    } catch (_) {
      return false;
    }
  }
}
