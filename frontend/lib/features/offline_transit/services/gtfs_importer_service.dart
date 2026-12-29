import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../../core/database/database_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/database/database_migrations.dart';

class GtfsImportProgress {
  const GtfsImportProgress({
    required this.stage,
    required this.rowsImported,
    required this.fraction,
  });

  final String stage;
  final int rowsImported;
  final double fraction;
}

/// Streams Delhi GTFS CSV files from `staticData.zip` into SQLite using
/// batched transactions without loading large CSVs into memory.
class GtfsImporterService {
  GtfsImporterService({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper();

  final DatabaseHelper _dbHelper;
  static const int _batchLimit = 5000;
  static const int _txCommitRows = 25000;

  /// Parses GTFS `HH:MM:SS` (including >= 24:00:00) into seconds since midnight.
  static int parseGtfsTimeToSeconds(String value) {
    final parts = value.trim().split(':');
    if (parts.length != 3) return 0;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    final s = int.tryParse(parts[2]) ?? 0;
    return h * 3600 + m * 60 + s;
  }

  /// Parses a single CSV line handling quoted fields with commas.
  static List<String> parseCsvLine(String line) {
    final out = <String>[];
    final buf = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          buf.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (ch == ',' && !inQuotes) {
        out.add(buf.toString());
        buf.clear();
      } else {
        buf.write(ch);
      }
    }
    out.add(buf.toString());
    return out;
  }

  /// Imports the bundled `assets/gtfs/staticData.zip` if not already imported.
  Future<bool> importBundledIfNeeded({
    void Function(GtfsImportProgress progress)? onProgress,
  }) async {
    if (await _dbHelper.isFullDatasetImported()) {
      return false;
    }
    final db = await _dbHelper.database;
    if (db == null) return false;

    final tempDir = await Directory.systemTemp.createTemp('yatrio_gtfs_');
    try {
      final zipFile = File(p.join(tempDir.path, 'staticData.zip'));
      final data = await rootBundle.load(DatabaseConstants.gtfsZipAssetPath);
      await zipFile.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
      await importFromZipFile(db, zipFile, tempDir, onProgress: onProgress);
      return true;
    } finally {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    }
  }

  /// Streams and imports all 8 GTFS files from [zipFile] into [db].
  Future<void> importFromZipFile(
    Database db,
    File zipFile,
    Directory workDir, {
    void Function(GtfsImportProgress progress)? onProgress,
  }) async {
    onProgress?.call(const GtfsImportProgress(
      stage: 'Preparing offline maps and transit data...',
      rowsImported: 0,
      fraction: 0.05,
    ));

    final extractedNames = await Isolate.run(() async {
      final inputStream = InputFileStream(zipFile.path);
      final archive = ZipDecoder().decodeStream(inputStream);
      final names = <String, String>{};
      for (final entry in archive.files) {
        if (!entry.isFile) continue;
        final baseName = p.basename(entry.name);
        final outPath = p.join(workDir.path, baseName);
        final outStream = OutputFileStream(outPath);
        entry.writeContent(outStream);
        await outStream.close();
        names[baseName] = outPath;
      }
      await inputStream.close();
      return names;
    });

    final extracted = {
      for (final e in extractedNames.entries) e.key: File(e.value),
    };

    await DatabaseMigrations.migrate(db, 1, DatabaseConstants.schemaVersion);

    // Mark dataset as importing so interrupted runs are never treated as ready.
    const importingId = 'delhi_gtfs_active';
    await db.insert(
      DatabaseConstants.tableDatasetMetadata,
      {
        'dataset_id': importingId,
        'city_name': 'Delhi',
        'country_name': 'India',
        'is_default': 1,
        'feed_version': DatabaseConstants.expectedFeedVersion,
        'feed_start_date': '',
        'feed_end_date': '',
        'imported_at': DateTime.now().toIso8601String(),
        'status': DatabaseConstants.statusImporting,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    try {
      var totalRows = 0;

      Future<void> runStage(
        String fileName,
        String label,
        double fraction,
        Future<int> Function(File file) importer, {
        bool required = true,
      }) async {
        final file = extracted[fileName];
        if (file == null || !file.existsSync()) {
          if (required) {
            throw StateError('Missing required GTFS file: $fileName');
          }
          return;
        }
        onProgress?.call(GtfsImportProgress(
          stage: label,
          rowsImported: totalRows,
          fraction: fraction,
        ));
        totalRows += await importer(file);
        await file.delete();
      }

      await runStage('agency.txt', 'Preparing transit agencies...', 0.10, (f) => _importAgencies(db, f));
      await runStage('calendar.txt', 'Preparing service schedules...', 0.15, (f) => _importCalendar(db, f));
      await runStage('routes.txt', 'Preparing bus routes...', 0.22, (f) => _importRoutes(db, f));
      await runStage('stops.txt', 'Preparing bus stops...', 0.30, (f) => _importStops(db, f));
      await runStage('trips.txt', 'Preparing route trips...', 0.42, (f) => _importTrips(db, f));
      await runStage('shapes.txt', 'Preparing route shapes...', 0.62, (f) => _importShapes(db, f), required: false);
      await runStage('stop_times.txt', 'Preparing timetable data...', 0.85, (f) => _importStopTimes(db, f));

      onProgress?.call(GtfsImportProgress(
        stage: 'Finalizing offline search indexes...',
        rowsImported: totalRows,
        fraction: 0.94,
      ));
      await DatabaseMigrations.createIndexes(db);

      final tripsCountRes = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM ${DatabaseConstants.tableTrips}',
      );
      final tripsCount = (tripsCountRes.first['cnt'] as int?) ?? 0;
      if (tripsCount == 0) {
        throw StateError('Validation failed: zero trips imported.');
      }

      final feedFile = extracted['feed_info.txt'];
      if (feedFile != null && feedFile.existsSync()) {
        await _importFeedInfo(db, feedFile);
        await feedFile.delete();
        await db.delete(
          DatabaseConstants.tableDatasetMetadata,
          where: 'dataset_id = ?',
          whereArgs: [importingId],
        );
      } else {
        await db.update(
          DatabaseConstants.tableDatasetMetadata,
          {
            'imported_at': DateTime.now().toIso8601String(),
            'status': DatabaseConstants.statusReady,
          },
          where: 'dataset_id = ?',
          whereArgs: [importingId],
        );
      }

      onProgress?.call(GtfsImportProgress(
        stage: 'Offline transit data ready',
        rowsImported: totalRows,
        fraction: 1.0,
      ));
    } catch (e, st) {
      debugPrint('GTFS fallback import failed: $e\n$st');
      await db.update(
        DatabaseConstants.tableDatasetMetadata,
        {'status': DatabaseConstants.statusFailed},
        where: 'dataset_id = ?',
        whereArgs: [importingId],
      );
      rethrow;
    }
  }

  Future<int> _streamCsvInBatches(
    Database db,
    File file,
    void Function(Batch batch, Map<String, int> idx, List<String> cols) onRow,
  ) async {
    var count = 0;
    Map<String, int>? headerIdx;
    final lines = file.openRead().transform(utf8.decoder).transform(const LineSplitter());

    var pendingRows = <List<String>>[];

    Future<void> flush() async {
      if (pendingRows.isEmpty || headerIdx == null) return;
      final rowsToWrite = pendingRows;
      pendingRows = <List<String>>[];
      await db.transaction((txn) async {
        final batch = txn.batch();
        var inBatch = 0;
        for (final cols in rowsToWrite) {
          onRow(batch, headerIdx!, cols);
          inBatch++;
          if (inBatch >= _batchLimit) {
            await batch.commit(noResult: true);
            inBatch = 0;
          }
        }
        if (inBatch > 0) {
          await batch.commit(noResult: true);
        }
      });
    }

    await for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final cols = parseCsvLine(line);
      if (headerIdx == null) {
        headerIdx = {
          for (var i = 0; i < cols.length; i++) cols[i].replaceAll('\uFEFF', '').trim(): i,
        };
        continue;
      }
      pendingRows.add(cols);
      count++;
      if (pendingRows.length >= _txCommitRows) {
        await flush();
      }
    }
    await flush();
    return count;
  }

  String _col(Map<String, int> idx, List<String> cols, String name, [String fallback = '']) {
    final i = idx[name];
    if (i == null || i >= cols.length) return fallback;
    return cols[i].trim();
  }

  Future<int> _importAgencies(Database db, File f) {
    return _streamCsvInBatches(db, f, (batch, idx, cols) {
      batch.insert(
        DatabaseConstants.tableAgencies,
        {
          'agency_id': _col(idx, cols, 'agency_id'),
          'agency_name': _col(idx, cols, 'agency_name'),
          'agency_url': _col(idx, cols, 'agency_url'),
          'agency_timezone': _col(idx, cols, 'agency_timezone', 'Asia/Kolkata'),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<int> _importCalendar(Database db, File f) {
    return _streamCsvInBatches(db, f, (batch, idx, cols) {
      batch.insert(
        DatabaseConstants.tableServiceCalendar,
        {
          'service_id': _col(idx, cols, 'service_id'),
          'monday': int.tryParse(_col(idx, cols, 'monday', '0')) ?? 0,
          'tuesday': int.tryParse(_col(idx, cols, 'tuesday', '0')) ?? 0,
          'wednesday': int.tryParse(_col(idx, cols, 'wednesday', '0')) ?? 0,
          'thursday': int.tryParse(_col(idx, cols, 'thursday', '0')) ?? 0,
          'friday': int.tryParse(_col(idx, cols, 'friday', '0')) ?? 0,
          'saturday': int.tryParse(_col(idx, cols, 'saturday', '0')) ?? 0,
          'sunday': int.tryParse(_col(idx, cols, 'sunday', '0')) ?? 0,
          'start_date': _col(idx, cols, 'start_date'),
          'end_date': _col(idx, cols, 'end_date'),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<int> _importRoutes(Database db, File f) {
    return _streamCsvInBatches(db, f, (batch, idx, cols) {
      batch.insert(
        DatabaseConstants.tableRoutes,
        {
          'route_id': _col(idx, cols, 'route_id'),
          'agency_id': _col(idx, cols, 'agency_id'),
          'route_short_name': _col(idx, cols, 'route_short_name'),
          'route_long_name': _col(idx, cols, 'route_long_name'),
          'route_desc': _col(idx, cols, 'route_desc'),
          'route_type': int.tryParse(_col(idx, cols, 'route_type', '3')) ?? 3,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<int> _importStops(Database db, File f) {
    return _streamCsvInBatches(db, f, (batch, idx, cols) {
      batch.insert(
        DatabaseConstants.tableStops,
        {
          'stop_id': _col(idx, cols, 'stop_id'),
          'stop_code': _col(idx, cols, 'stop_code'),
          'stop_name': _col(idx, cols, 'stop_name'),
          'stop_lat': double.tryParse(_col(idx, cols, 'stop_lat', '0')) ?? 0.0,
          'stop_lon': double.tryParse(_col(idx, cols, 'stop_lon', '0')) ?? 0.0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<int> _importTrips(Database db, File f) {
    return _streamCsvInBatches(db, f, (batch, idx, cols) {
      batch.insert(
        DatabaseConstants.tableTrips,
        {
          'trip_id': _col(idx, cols, 'trip_id'),
          'route_id': _col(idx, cols, 'route_id'),
          'service_id': _col(idx, cols, 'service_id'),
          'trip_headsign': _col(idx, cols, 'trip_headsign'),
          'direction_id': int.tryParse(_col(idx, cols, 'direction_id', '0')) ?? 0,
          'shape_id': _col(idx, cols, 'shape_id'),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<int> _importShapes(Database db, File f) {
    return _streamCsvInBatches(db, f, (batch, idx, cols) {
      batch.insert(
        DatabaseConstants.tableShapes,
        {
          'shape_id': _col(idx, cols, 'shape_id'),
          'shape_pt_lat': double.tryParse(_col(idx, cols, 'shape_pt_lat', '0')) ?? 0.0,
          'shape_pt_lon': double.tryParse(_col(idx, cols, 'shape_pt_lon', '0')) ?? 0.0,
          'shape_pt_sequence': int.tryParse(_col(idx, cols, 'shape_pt_sequence', '0')) ?? 0,
          'shape_dist_traveled': double.tryParse(_col(idx, cols, 'shape_dist_traveled', '')),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<int> _importStopTimes(Database db, File f) {
    return _streamCsvInBatches(db, f, (batch, idx, cols) {
      final arr = _col(idx, cols, 'arrival_time');
      final dep = _col(idx, cols, 'departure_time', arr);
      batch.insert(
        DatabaseConstants.tableStopTimes,
        {
          'trip_id': _col(idx, cols, 'trip_id'),
          'arrival_time': arr,
          'departure_time': dep,
          'arrival_seconds': parseGtfsTimeToSeconds(arr),
          'departure_seconds': parseGtfsTimeToSeconds(dep),
          'stop_id': _col(idx, cols, 'stop_id'),
          'stop_sequence': int.tryParse(_col(idx, cols, 'stop_sequence', '0')) ?? 0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> _importFeedInfo(Database db, File f) async {
    final lines = await f.readAsLines();
    if (lines.length < 2) return;
    final headers = parseCsvLine(lines.first);
    final idx = {for (var i = 0; i < headers.length; i++) headers[i].trim(): i};
    final cols = parseCsvLine(lines[1]);

    await db.insert(
      DatabaseConstants.tableDatasetMetadata,
      {
        'dataset_id': 'delhi_gtfs_${_col(idx, cols, 'feed_version', 'v32')}',
        'city_name': 'Delhi',
        'country_name': 'India',
        'is_default': 1,
        'feed_version': _col(idx, cols, 'feed_version', DatabaseConstants.expectedFeedVersion),
        'feed_start_date': _col(idx, cols, 'feed_start_date'),
        'feed_end_date': _col(idx, cols, 'feed_end_date'),
        'imported_at': DateTime.now().toIso8601String(),
        'status': 'ready',
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
