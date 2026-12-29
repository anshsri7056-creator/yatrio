import 'dart:async';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:sqlite3/sqlite3.dart';

import 'database_builder.dart';
import 'gtfs_csv_parser.dart';
import 'gtfs_validator.dart';

class GtfsImporter {
  static const int _batchSize = 25000;

  Future<ImportReport> importFromZip({
    required String zipPath,
    required String outputDbPath,
    required String cityName,
    String country = 'India',
    bool isDemo = true,
    int? maxTrips,
    void Function(String stage)? onProgress,
  }) async {
    final report = ImportReport();
    final outFile = File(outputDbPath);
    if (outFile.existsSync()) {
      outFile.deleteSync();
    }
    outFile.parent.createSync(recursive: true);

    final inputStream = InputFileStream(zipPath);
    final archive = ZipDecoder().decodeStream(inputStream);

    final db = sqlite3.open(outputDbPath);
    try {
      DatabaseBuilder.createSchema(db);

      final agencyIds = <String>{};
      final routeIds = <String>{};
      final stopIds = <String>{};
      final serviceIds = <String>{};
      final tripIds = <String>{};
      final shapeIdsNeeded = <String>{};

      var feedVersion = '';
      var feedStart = '';
      var feedEnd = '';

      // 1. feed_info.txt (optional)
      final feedEntry = _findEntry(archive, 'feed_info.txt');
      if (feedEntry != null) {
        await _streamArchiveEntry(feedEntry, (header, row) {
          feedVersion = _col(header, row, 'feed_version');
          feedStart = _col(header, row, 'feed_start_date');
          feedEnd = _col(header, row, 'feed_end_date');
        });
      }

      // 2. agency.txt
      onProgress?.call('Importing agencies...');
      final agencyEntry = _requireEntry(archive, 'agency.txt');
      final agencyStmt = db.prepare(
        'INSERT OR IGNORE INTO agencies(agency_id, agency_name, agency_url, agency_timezone) VALUES (?,?,?,?)',
      );
      db.execute('BEGIN TRANSACTION;');
      await _streamArchiveEntry(agencyEntry, (header, row) {
        final id = _col(header, row, 'agency_id');
        final name = _col(header, row, 'agency_name');
        final url = _col(header, row, 'agency_url');
        final tz = _col(header, row, 'agency_timezone');
        if (id.isEmpty || name.isEmpty) {
          report.invalidRows++;
          return;
        }
        if (!agencyIds.add(id)) {
          report.duplicateRows++;
          return;
        }
        agencyStmt.execute([id, name, url, tz]);
        report.agenciesImported++;
      });
      db.execute('COMMIT;');
      agencyStmt.dispose();

      // 3. calendar.txt
      onProgress?.call('Importing service_calendar...');
      final calEntry = _requireEntry(archive, 'calendar.txt');
      final calStmt = db.prepare('''
        INSERT OR IGNORE INTO service_calendar(
          service_id, monday, tuesday, wednesday, thursday, friday, saturday, sunday, start_date, end_date
        ) VALUES (?,?,?,?,?,?,?,?,?,?)
      ''');
      db.execute('BEGIN TRANSACTION;');
      await _streamArchiveEntry(calEntry, (header, row) {
        final id = _col(header, row, 'service_id');
        if (id.isEmpty || !serviceIds.add(id)) {
          report.invalidRows++;
          return;
        }
        calStmt.execute([
          id,
          int.tryParse(_col(header, row, 'monday')) ?? 0,
          int.tryParse(_col(header, row, 'tuesday')) ?? 0,
          int.tryParse(_col(header, row, 'wednesday')) ?? 0,
          int.tryParse(_col(header, row, 'thursday')) ?? 0,
          int.tryParse(_col(header, row, 'friday')) ?? 0,
          int.tryParse(_col(header, row, 'saturday')) ?? 0,
          int.tryParse(_col(header, row, 'sunday')) ?? 0,
          _col(header, row, 'start_date'),
          _col(header, row, 'end_date'),
        ]);
        report.calendarImported++;
      });
      db.execute('COMMIT;');
      calStmt.dispose();

      // 4. calendar_dates.txt (optional)
      final calDatesEntry = _findEntry(archive, 'calendar_dates.txt');
      if (calDatesEntry != null) {
        final cdStmt = db.prepare(
          'INSERT OR IGNORE INTO calendar_dates(service_id, date, exception_type) VALUES (?,?,?)',
        );
        db.execute('BEGIN TRANSACTION;');
        await _streamArchiveEntry(calDatesEntry, (header, row) {
          final sid = _col(header, row, 'service_id');
          final date = _col(header, row, 'date');
          final ex = int.tryParse(_col(header, row, 'exception_type'));
          if (sid.isEmpty || date.isEmpty || ex == null) {
            report.invalidRows++;
            return;
          }
          cdStmt.execute([sid, date, ex]);
          report.calendarDatesImported++;
        });
        db.execute('COMMIT;');
        cdStmt.dispose();
      }

      // 5. routes.txt
      onProgress?.call('Importing routes...');
      final routesEntry = _requireEntry(archive, 'routes.txt');
      final routeStmt = db.prepare('''
        INSERT OR IGNORE INTO routes(route_id, agency_id, route_short_name, route_long_name, route_desc, route_type)
        VALUES (?,?,?,?,?,?)
      ''');
      db.execute('BEGIN TRANSACTION;');
      await _streamArchiveEntry(routesEntry, (header, row) {
        final id = _col(header, row, 'route_id');
        final agencyId = _col(header, row, 'agency_id');
        if (id.isEmpty) {
          report.invalidRows++;
          return;
        }
        if (agencyId.isNotEmpty && !agencyIds.contains(agencyId)) {
          report.foreignKeyErrors++;
          report.addWarning('Route $id references missing agency $agencyId');
          return;
        }
        if (!routeIds.add(id)) {
          report.duplicateRows++;
          return;
        }
        routeStmt.execute([
          id,
          agencyId,
          _col(header, row, 'route_short_name'),
          _col(header, row, 'route_long_name'),
          _col(header, row, 'route_desc'),
          int.tryParse(_col(header, row, 'route_type')) ?? 3,
        ]);
        report.routesImported++;
      });
      db.execute('COMMIT;');
      routeStmt.dispose();

      // 6. stops.txt
      onProgress?.call('Importing stops...');
      final stopsEntry = _requireEntry(archive, 'stops.txt');
      final stopStmt = db.prepare(
        'INSERT OR IGNORE INTO stops(stop_id, stop_code, stop_name, stop_lat, stop_lon) VALUES (?,?,?,?,?)',
      );
      db.execute('BEGIN TRANSACTION;');
      await _streamArchiveEntry(stopsEntry, (header, row) {
        final id = _col(header, row, 'stop_id');
        final name = _col(header, row, 'stop_name');
        final lat = double.tryParse(_col(header, row, 'stop_lat'));
        final lon = double.tryParse(_col(header, row, 'stop_lon'));
        if (id.isEmpty || name.isEmpty || !GtfsValidator.isValidCoordinates(lat, lon)) {
          report.invalidRows++;
          return;
        }
        if (!stopIds.add(id)) {
          report.duplicateRows++;
          return;
        }
        stopStmt.execute([id, _col(header, row, 'stop_code'), name, lat!, lon!]);
        report.stopsImported++;
      });
      db.execute('COMMIT;');
      stopStmt.dispose();

      // 7. trips.txt
      onProgress?.call('Importing trips...');
      final tripsEntry = _requireEntry(archive, 'trips.txt');
      final tripStmt = db.prepare('''
        INSERT OR IGNORE INTO trips(trip_id, route_id, service_id, trip_headsign, direction_id, shape_id)
        VALUES (?,?,?,?,?,?)
      ''');
      var tripCount = 0;
      db.execute('BEGIN TRANSACTION;');
      await _streamArchiveEntry(tripsEntry, (header, row) {
        if (maxTrips != null && tripCount >= maxTrips) return;
        final id = _col(header, row, 'trip_id');
        final routeId = _col(header, row, 'route_id');
        final serviceId = _col(header, row, 'service_id');
        if (id.isEmpty || !routeIds.contains(routeId) || !serviceIds.contains(serviceId)) {
          report.foreignKeyErrors++;
          return;
        }
        if (!tripIds.add(id)) {
          report.duplicateRows++;
          return;
        }
        final shapeId = _col(header, row, 'shape_id');
        if (shapeId.isNotEmpty) shapeIdsNeeded.add(shapeId);
        tripStmt.execute([
          id,
          routeId,
          serviceId,
          _col(header, row, 'trip_headsign'),
          int.tryParse(_col(header, row, 'direction_id')) ?? 0,
          shapeId,
        ]);
        report.tripsImported++;
        tripCount++;
        if (tripCount % _batchSize == 0) {
          db.execute('COMMIT;');
          db.execute('BEGIN TRANSACTION;');
        }
      });
      db.execute('COMMIT;');
      tripStmt.dispose();

      // 8. stop_times.txt (streaming batched transactions)
      onProgress?.call('Importing stop_times (streaming)...');
      final stopTimesEntry = _requireEntry(archive, 'stop_times.txt');
      final stStmt = db.prepare('''
        INSERT OR IGNORE INTO stop_times(
          trip_id, arrival_time, departure_time, arrival_seconds, departure_seconds, stop_id, stop_sequence
        ) VALUES (?,?,?,?,?,?,?)
      ''');
      var stBatch = 0;
      db.execute('BEGIN TRANSACTION;');
      await _streamArchiveEntry(stopTimesEntry, (header, row) {
        final tripId = _col(header, row, 'trip_id');
        if (!tripIds.contains(tripId)) {
          if (maxTrips == null) report.foreignKeyErrors++;
          return;
        }
        final stopId = _col(header, row, 'stop_id');
        if (!stopIds.contains(stopId)) {
          report.foreignKeyErrors++;
          return;
        }
        final arrRaw = _col(header, row, 'arrival_time');
        final depRaw = _col(header, row, 'departure_time');
        final arrSec = GtfsCsvParser.parseGtfsTimeSeconds(arrRaw);
        final depSec = GtfsCsvParser.parseGtfsTimeSeconds(depRaw);
        final seq = int.tryParse(_col(header, row, 'stop_sequence'));
        if (arrSec == null || depSec == null || seq == null) {
          report.invalidRows++;
          return;
        }
        stStmt.execute([tripId, arrRaw, depRaw, arrSec, depSec, stopId, seq]);
        report.stopTimesImported++;
        stBatch++;
        if (stBatch >= _batchSize) {
          db.execute('COMMIT;');
          db.execute('BEGIN TRANSACTION;');
          stBatch = 0;
          onProgress?.call('Imported ${report.stopTimesImported} stop_times...');
        }
      });
      db.execute('COMMIT;');
      stStmt.dispose();

      // 9. shapes.txt (optional, streaming batched transactions)
      final shapesEntry = _findEntry(archive, 'shapes.txt');
      if (shapesEntry != null) {
        onProgress?.call('Importing shapes (streaming)...');
        final shStmt = db.prepare('''
          INSERT OR IGNORE INTO shapes(shape_id, shape_pt_lat, shape_pt_lon, shape_pt_sequence, shape_dist_traveled)
          VALUES (?,?,?,?,?)
        ''');
        var shBatch = 0;
        db.execute('BEGIN TRANSACTION;');
        await _streamArchiveEntry(shapesEntry, (header, row) {
          final shapeId = _col(header, row, 'shape_id');
          if (maxTrips != null && !shapeIdsNeeded.contains(shapeId)) {
            return;
          }
          final lat = double.tryParse(_col(header, row, 'shape_pt_lat'));
          final lon = double.tryParse(_col(header, row, 'shape_pt_lon'));
          final seq = int.tryParse(_col(header, row, 'shape_pt_sequence'));
          if (shapeId.isEmpty || !GtfsValidator.isValidCoordinates(lat, lon) || seq == null) {
            report.invalidRows++;
            return;
          }
          final dist = double.tryParse(_col(header, row, 'shape_dist_traveled')) ?? 0.0;
          shStmt.execute([shapeId, lat!, lon!, seq, dist]);
          report.shapesImported++;
          shBatch++;
          if (shBatch >= _batchSize) {
            db.execute('COMMIT;');
            db.execute('BEGIN TRANSACTION;');
            shBatch = 0;
            onProgress?.call('Imported ${report.shapesImported} shape points...');
          }
        });
        db.execute('COMMIT;');
        shStmt.dispose();
      }

      // 10. Dataset metadata (mark 'importing' -> validate -> mark 'ready')
      final datasetId =
          '${cityName.toLowerCase()}_gtfs_${feedVersion.isNotEmpty ? feedVersion : DateTime.now().millisecondsSinceEpoch}';
      final nowIso = DateTime.now().toIso8601String();
      db.execute(
        '''
        INSERT OR REPLACE INTO dataset_metadata(
          dataset_id, city_name, country_name, is_default, feed_version, feed_start_date, feed_end_date, imported_at, status
        ) VALUES (?,?,?,?,?,?,?,?,?)
        ''',
        [
          datasetId,
          cityName,
          country,
          isDemo ? 1 : 0,
          feedVersion.isNotEmpty ? feedVersion : 'v32',
          feedStart,
          feedEnd,
          nowIso,
          'importing',
        ],
      );

      // 11. Indexes after bulk insert
      onProgress?.call('Creating SQLite indexes...');
      DatabaseBuilder.createIndexes(db);
      db.execute('ANALYZE;');

      // 12. Validate core tables & mark ready only after validation passes
      if (report.routesImported == 0 ||
          report.stopsImported == 0 ||
          report.tripsImported == 0 ||
          report.stopTimesImported == 0) {
        db.execute(
          'UPDATE dataset_metadata SET status = ? WHERE dataset_id = ?',
          ['failed', datasetId],
        );
        throw StateError('GTFS validation failed: required tables are empty.');
      }

      db.execute(
        'UPDATE dataset_metadata SET status = ? WHERE dataset_id = ?',
        ['ready', datasetId],
      );
      db.execute('PRAGMA journal_mode = DELETE;');
      onProgress?.call('Compacting SQLite database (VACUUM)...');
      db.execute('VACUUM;');
    } finally {
      db.dispose();
      await inputStream.close();
    }

    return report;
  }

  ArchiveFile? _findEntry(Archive archive, String fileName) {
    for (final file in archive.files) {
      if (!file.isFile) continue;
      if (file.name == fileName || file.name.endsWith('/$fileName')) {
        return file;
      }
    }
    return null;
  }

  ArchiveFile _requireEntry(Archive archive, String fileName) {
    final entry = _findEntry(archive, fileName);
    if (entry == null) {
      throw StateError('Required GTFS file "$fileName" missing from archive.');
    }
    return entry;
  }

  Future<void> _streamArchiveEntry(
    ArchiveFile entry,
    void Function(Map<String, int> header, List<String> row) onRow,
  ) async {
    final outStream = OutputMemoryStream();
    entry.writeContent(outStream);
    final bytes = outStream.getBytes();
    final controller = StreamController<List<int>>();
    // Chunk into 64KB slices so LineSplitter streams smoothly without huge string copies.
    const chunkSize = 65536;
    Future<void>.microtask(() {
      for (var i = 0; i < bytes.length; i += chunkSize) {
        final end = (i + chunkSize < bytes.length) ? i + chunkSize : bytes.length;
        controller.add(bytes.sublist(i, end));
      }
      controller.close();
    });

    late Map<String, int> headerMap;
    await for (final row in GtfsCsvParser.streamRows(
      controller.stream,
      onHeader: (h) => headerMap = h,
    )) {
      onRow(headerMap, row);
    }
  }

  String _col(Map<String, int> header, List<String> row, String name) {
    final idx = header[name];
    if (idx == null || idx >= row.length) return '';
    return row[idx];
  }
}
