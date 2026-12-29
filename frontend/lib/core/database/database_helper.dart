import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'database_constants.dart';
import 'database_migrations.dart';

/// Opens and manages the offline GTFS SQLite database (`transit.db`).
class DatabaseHelper {
  DatabaseHelper({Database? testDatabase}) : _db = testDatabase;

  Database? _db;
  Future<Database?>? _openFuture;
  String? _lastError;
  String? get lastError => _lastError;

  Future<Database?> get database async {
    if (_db != null) return _db;
    return open();
  }

  Future<Database?> open() async {
    if (_db != null) return _db;
    if (_openFuture != null) return _openFuture!;
    _openFuture = _openInternal();
    try {
      return await _openFuture!;
    } finally {
      _openFuture = null;
    }
  }

  Future<Database?> _openInternal() async {
    if (_db != null) return _db;
    _lastError = null;
    try {
      final dbDir = await getDatabasesPath();
      final dbPath = p.join(dbDir, DatabaseConstants.dbFileName);
      final file = File(dbPath);

      if (!file.existsSync() || file.lengthSync() == 0) {
        await _copyAssetDatabaseIfPresent(file);
      }

      final db = await openDatabase(
        dbPath,
        version: DatabaseConstants.schemaVersion,
        onConfigure: (db) async {
          await db.rawQuery('PRAGMA journal_mode = WAL');
          await db.rawQuery('PRAGMA synchronous = NORMAL');
          await db.rawQuery('PRAGMA foreign_keys = OFF');
          await db.rawQuery('PRAGMA temp_store = MEMORY');
          await db.rawQuery('PRAGMA cache_size = -16000');
          await db.rawQuery('PRAGMA mmap_size = 67108864');
        },
        onCreate: (db, version) async {
          await DatabaseMigrations.ensureSchema(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          await DatabaseMigrations.migrate(db, oldVersion, newVersion);
        },
        onOpen: (db) async {
          // Fast-path: skip full DDL sweep when canonical column already exists.
          final cols = await db.rawQuery('PRAGMA table_info(dataset_metadata)');
          final hasCountryName = cols.any((r) => r['name'] == 'country_name');
          if (!hasCountryName) {
            await DatabaseMigrations.migrate(db, 1, DatabaseConstants.schemaVersion);
          }
        },
      );

      final valid = await DatabaseMigrations.verifyIntegrity(db);
      if (!valid) {
        await db.close();
        _lastError = 'Offline GTFS database is corrupted or incomplete.';
        return null;
      }

      _db = db;
      return _db;
    } on MissingPluginException {
      _lastError = 'SQLite plugin is unavailable in this environment.';
      return null;
    } catch (e) {
      _lastError = 'Failed to open offline transit database: $e';
      return null;
    }
  }

  /// Returns true when the full Delhi GTFS dataset has been validated and marked ready.
  Future<bool> isFullDatasetImported() async {
    final db = await database;
    if (db == null) return false;
    try {
      final meta = await db.query(
        DatabaseConstants.tableDatasetMetadata,
        where: 'status = ?',
        whereArgs: [DatabaseConstants.statusReady],
        orderBy: 'imported_at DESC',
        limit: 1,
      );
      if (meta.isEmpty) return false;
      final countRes = await db.rawQuery('SELECT COUNT(*) AS cnt FROM ${DatabaseConstants.tableTrips}');
      final tripCount = (countRes.first['cnt'] as int?) ?? 0;
      return tripCount >= DatabaseConstants.expectedMinTripsForFullImport;
    } catch (_) {
      return false;
    }
  }

  Future<void> _copyAssetDatabaseIfPresent(File targetFile) async {
    final tempFile = File('${targetFile.path}.tmp');
    try {
      targetFile.parent.createSync(recursive: true);
      Uint8List? rawBytes;
      try {
        final gzData = await rootBundle.load(DatabaseConstants.assetDbGzPath);
        final gzBytes = gzData.buffer.asUint8List(
          gzData.offsetInBytes,
          gzData.lengthInBytes,
        );
        rawBytes = Uint8List.fromList(
          await Isolate.run(() => gzip.decode(gzBytes)),
        );
      } catch (_) {
        final data = await rootBundle.load(DatabaseConstants.assetDbPath);
        rawBytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
      }
      await tempFile.writeAsBytes(rawBytes, flush: true);
      if (targetFile.existsSync()) {
        await targetFile.delete();
      }
      await tempFile.rename(targetFile.path);
    } catch (_) {
      if (tempFile.existsSync()) {
        try {
          await tempFile.delete();
        } catch (_) {}
      }
      // If prebuilt asset is absent, onCreate will initialize an empty schema for fallback.
    }
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
