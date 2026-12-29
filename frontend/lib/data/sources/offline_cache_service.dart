import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/constants/api_constants.dart';
import '../models/location_model.dart';
import '../models/osm_bus_stop_model.dart';
import '../models/route_model.dart';
import '../../models/favourite_route_model.dart';
import '../../models/favourite_stop_model.dart';

/// SQLite-backed offline cache for searched locations, Overpass bus stops, OSRM routes,
/// and previously viewed OSM map tiles (bounded to respect OSM tile usage policies).
class OfflineCacheService {
  OfflineCacheService({Database? testDatabase}) : _db = testDatabase;

  Database? _db;
  bool _unavailable = false;

  Future<Database?> _database() async {
    if (_db != null) return _db;
    if (_unavailable) return null;
    try {
      final dbPath = await getDatabasesPath();
      final fullPath = p.join(dbPath, 'yatrio_osm_cache.db');
      _db = await openDatabase(
        fullPath,
        version: 4,
        onCreate: (db, _) async {
          await _createTablesV1(db);
          await _createFavouritesTable(db);
          await _createFavouriteStopsTable(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await _createFavouritesTable(db);
          }
          if (oldVersion < 3) {
            await _createFavouriteStopsTable(db);
          }
          if (oldVersion < 4) {
            // Clear city-specific stale caches when migrating from Bhopal to Delhi,
            // while preserving user favourites.
            await db.delete('cached_searches');
            await db.delete('cached_bus_stops');
            await db.delete('cached_routes');
            await db.delete('cached_tiles');
          }
        },
      );
      return _db;
    } on MissingPluginException {
      _unavailable = true;
      return null;
    } catch (_) {
      _unavailable = true;
      return null;
    }
  }

  String _normalizeQuery(String query) => query.trim().toLowerCase();

  String _areaKey(double lat, double lng) =>
      '${lat.toStringAsFixed(2)}_${lng.toStringAsFixed(2)}';

  String _routeKey(double oLat, double oLng, double dLat, double dLng) =>
      '${oLat.toStringAsFixed(3)},${oLng.toStringAsFixed(3)}->'
      '${dLat.toStringAsFixed(3)},${dLng.toStringAsFixed(3)}';

  Future<void> saveSearchResults(String query, List<LocationModel> results) async {
    final db = await _database();
    if (db == null || results.isEmpty) return;
    final now = DateTime.now();
    final encoded = jsonEncode(
      results.map((r) => r.copyWith(cachedAt: now).toJson()).toList(),
    );
    await db.insert(
      'cached_searches',
      {
        'query_key': _normalizeQuery(query),
        'payload': encoded,
        'updated_at': now.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<LocationModel>> getCachedSearchResults(String query) async {
    final db = await _database();
    if (db == null) return const [];
    final rows = await db.query(
      'cached_searches',
      where: 'query_key = ?',
      whereArgs: [_normalizeQuery(query)],
      limit: 1,
    );
    if (rows.isEmpty) return const [];
    final raw = rows.first['payload']?.toString();
    if (raw == null) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map((m) => LocationModel.fromJson(m, isCached: true))
        .toList(growable: false);
  }

  Future<List<LocationModel>> getRecentSearches({int limit = 10}) async {
    final db = await _database();
    if (db == null) return const [];
    final rows = await db.query(
      'cached_searches',
      orderBy: 'updated_at DESC',
      limit: limit,
    );
    final results = <LocationModel>[];
    for (final row in rows) {
      final raw = row['payload']?.toString();
      if (raw == null) continue;
      final decoded = jsonDecode(raw);
      if (decoded is List && decoded.isNotEmpty && decoded.first is Map<String, dynamic>) {
        results.add(
          LocationModel.fromJson(decoded.first as Map<String, dynamic>, isCached: true),
        );
      }
    }
    return results;
  }

  Future<void> saveBusStops(double lat, double lng, List<OsmBusStopModel> stops) async {
    final db = await _database();
    if (db == null) return;
    await db.insert(
      'cached_bus_stops',
      {
        'area_key': _areaKey(lat, lng),
        'payload': jsonEncode(stops.map((s) => s.toJson()).toList()),
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<OsmBusStopModel>> getCachedBusStops(double lat, double lng) async {
    final db = await _database();
    if (db == null) return const [];
    final rows = await db.query(
      'cached_bus_stops',
      where: 'area_key = ?',
      whereArgs: [_areaKey(lat, lng)],
      limit: 1,
    );
    if (rows.isEmpty) return const [];
    final raw = rows.first['payload']?.toString();
    if (raw == null) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map((m) => OsmBusStopModel.fromJson(m, isCached: true))
        .toList(growable: false);
  }

  Future<void> saveRoute(OsmRouteModel route) async {
    final db = await _database();
    if (db == null) return;
    final now = DateTime.now();
    await db.insert(
      'cached_routes',
      {
        'route_key': _routeKey(
          route.origin.latitude,
          route.origin.longitude,
          route.destination.latitude,
          route.destination.longitude,
        ),
        'payload': jsonEncode(route.copyWith(fetchedAt: now).toJson()),
        'updated_at': now.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<OsmRouteModel?> getCachedRoute(
    double oLat,
    double oLng,
    double dLat,
    double dLng,
  ) async {
    final db = await _database();
    if (db == null) return null;
    final rows = await db.query(
      'cached_routes',
      where: 'route_key = ?',
      whereArgs: [_routeKey(oLat, oLng, dLat, dLng)],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final raw = rows.first['payload']?.toString();
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;
    return OsmRouteModel.fromJson(decoded, isCached: true);
  }

  Future<Uint8List?> getCachedTile(int z, int x, int y) async {
    final db = await _database();
    if (db == null) return null;
    final key = '$z/$x/$y';
    final rows = await db.query(
      'cached_tiles',
      columns: ['bytes'],
      where: 'tile_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final bytes = rows.first['bytes'];
    if (bytes is Uint8List) {
      await db.update(
        'cached_tiles',
        {'accessed_at': DateTime.now().millisecondsSinceEpoch},
        where: 'tile_key = ?',
        whereArgs: [key],
      );
      return bytes;
    }
    return null;
  }

  Future<void> saveTile(int z, int x, int y, Uint8List bytes) async {
    final db = await _database();
    if (db == null) return;
    await db.insert(
      'cached_tiles',
      {
        'tile_key': '$z/$x/$y',
        'bytes': bytes,
        'accessed_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await _evictOldTilesIfNeeded(db);
  }

  Future<void> _evictOldTilesIfNeeded(Database db) async {
    final countResult = await db.rawQuery('SELECT COUNT(*) AS cnt FROM cached_tiles');
    final count = Sqflite.firstIntValue(countResult) ?? 0;
    if (count <= ApiConstants.maxCachedTiles) return;
    final excess = count - ApiConstants.maxCachedTiles;
    await db.rawDelete(
      '''
      DELETE FROM cached_tiles WHERE tile_key IN (
        SELECT tile_key FROM cached_tiles ORDER BY accessed_at ASC LIMIT ?
      )
      ''',
      [excess],
    );
  }

  Future<void> _createTablesV1(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_searches (
        query_key TEXT PRIMARY KEY,
        payload TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_bus_stops (
        area_key TEXT PRIMARY KEY,
        payload TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_routes (
        route_key TEXT PRIMARY KEY,
        payload TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cached_tiles (
        tile_key TEXT PRIMARY KEY,
        bytes BLOB NOT NULL,
        accessed_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _createFavouritesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_favourite_routes (
        id TEXT PRIMARY KEY,
        payload TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> saveLocalFavouriteRoutes(List<FavouriteRouteModel> routes) async {
    final db = await _database();
    if (db == null) return;
    await db.delete('local_favourite_routes');
    for (final r in routes) {
      await db.insert(
        'local_favourite_routes',
        {
          'id': r.id,
          'payload': jsonEncode(r.toJson()),
          'updated_at': (r.updatedAt ?? DateTime.now()).millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  Future<List<FavouriteRouteModel>> getLocalFavouriteRoutes() async {
    final db = await _database();
    if (db == null) return const [];
    final rows = await db.query(
      'local_favourite_routes',
      orderBy: 'updated_at DESC',
    );
    return rows
        .map((row) {
          final raw = row['payload']?.toString();
          if (raw == null) return null;
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic>) {
            return FavouriteRouteModel.fromJson(decoded);
          }
          return null;
        })
        .whereType<FavouriteRouteModel>()
        .toList(growable: false);
  }

  Future<void> _createFavouriteStopsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_favourite_stops (
        id TEXT PRIMARY KEY,
        payload TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> saveLocalFavouriteStops(List<FavouriteStopModel> stops) async {
    final db = await _database();
    if (db == null) return;
    await db.delete('local_favourite_stops');
    for (final s in stops) {
      await db.insert(
        'local_favourite_stops',
        {
          'id': s.id,
          'payload': jsonEncode(s.toJson()),
          'created_at': (s.createdAt ?? DateTime.now()).millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  Future<List<FavouriteStopModel>> getLocalFavouriteStops() async {
    final db = await _database();
    if (db == null) return const [];
    final rows = await db.query(
      'local_favourite_stops',
      orderBy: 'created_at DESC',
    );
    return rows
        .map((row) {
          final raw = row['payload']?.toString();
          if (raw == null) return null;
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic>) {
            return FavouriteStopModel.fromJson(decoded);
          }
          return null;
        })
        .whereType<FavouriteStopModel>()
        .toList(growable: false);
  }
}
