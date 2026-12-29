import 'dart:io';

import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  test('prebuilt Delhi transit.db has v3 schema, indexes, and full GTFS data', () {
    final dbFile = File('gtfs/out/transit.db');
    final gzFile = File('../frontend/assets/database/transit.db.gz');
    expect(dbFile.existsSync(), isTrue);
    expect(gzFile.existsSync(), isTrue);

    final db = sqlite3.open(dbFile.path, mode: OpenMode.readOnly);
    try {
      final userVersion = db.select('PRAGMA user_version').first['user_version'];
      expect(userVersion, 3);

      final cols = db
          .select('PRAGMA table_info(dataset_metadata)')
          .map((r) => r['name'] as String)
          .toSet();
      expect(
        cols,
        containsAll([
          'dataset_id',
          'city_name',
          'country_name',
          'is_default',
          'feed_version',
          'feed_start_date',
          'feed_end_date',
          'imported_at',
          'status',
        ]),
      );

      final meta = db.select("SELECT * FROM dataset_metadata WHERE status = 'ready'");
      expect(meta, isNotEmpty);
      expect(meta.first['city_name'], 'Delhi');
      expect(meta.first['country_name'], 'India');

      final trips = db.select('SELECT COUNT(*) AS c FROM trips').first['c'] as int;
      final stops = db.select('SELECT COUNT(*) AS c FROM stops').first['c'] as int;
      final routes = db.select('SELECT COUNT(*) AS c FROM routes').first['c'] as int;
      final stopTimes = db.select('SELECT COUNT(*) AS c FROM stop_times').first['c'] as int;
      final shapes = db.select('SELECT COUNT(*) AS c FROM shapes').first['c'] as int;

      expect(trips, greaterThan(50000));
      expect(stops, greaterThan(5000));
      expect(routes, greaterThan(2000));
      expect(stopTimes, greaterThan(2000000));
      expect(shapes, greaterThan(500000));
    } finally {
      db.dispose();
    }
  });
}
