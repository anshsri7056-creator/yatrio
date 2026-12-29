import '../../../core/database/database_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../core/utils/search_normalizer.dart';
import '../models/stop_model.dart';

class GtfsStopRouteInfo {
  const GtfsStopRouteInfo({
    required this.routeId,
    required this.routeShortName,
    required this.routeLongName,
    this.nextDepartureTime,
  });

  final String routeId;
  final String routeShortName;
  final String routeLongName;
  final String? nextDepartureTime;
}

class GtfsStopRepository {
  GtfsStopRepository({required this.dbHelper});

  final DatabaseHelper dbHelper;
  final Map<String, List<GtfsStopRouteInfo>> _routesServingStopCache = {};
  final Map<String, GtfsStopModel?> _stopByIdCache = {};
  final Map<String, List<GtfsStopModel>> _searchCache = {};

  Future<List<GtfsStopModel>> searchStops(String query, {int limit = 10}) async {
    final normalized = SearchNormalizer.normalizeLower(query);
    final cacheKey = '$normalized|$limit';
    final cached = _searchCache[cacheKey];
    if (cached != null) return cached;

    final db = await dbHelper.database;
    if (db == null) return const [];
    if (normalized.isEmpty) {
      final rows = await db.query(
        DatabaseConstants.tableStops,
        orderBy: 'stop_name ASC',
        limit: limit,
      );
      final list = rows.map(GtfsStopModel.fromMap).toList(growable: false);
      if (_searchCache.length > 100) _searchCache.clear();
      _searchCache[cacheKey] = list;
      return list;
    }

    final prefixPattern = '$normalized%';
    final containsPattern = '%$normalized%';
    final rows = await db.rawQuery(
      '''
      SELECT stop_id, stop_code, stop_name, stop_lat, stop_lon
      FROM ${DatabaseConstants.tableStops}
      WHERE stop_name LIKE ? COLLATE NOCASE OR stop_code LIKE ? COLLATE NOCASE
      ORDER BY
        CASE
          WHEN stop_name LIKE ? COLLATE NOCASE THEN 0
          ELSE 1
        END,
        LENGTH(stop_name) ASC,
        stop_name ASC
      LIMIT ?
      ''',
      [containsPattern, containsPattern, prefixPattern, limit * 2],
    );

    final seenNames = <String>{};
    final unique = <GtfsStopModel>[];
    for (final row in rows) {
      final stop = GtfsStopModel.fromMap(row);
      final nameKey = stop.stopName.trim().toLowerCase();
      if (seenNames.add(nameKey)) {
        unique.add(stop);
        if (unique.length >= limit) break;
      }
    }
    if (_searchCache.length > 100) _searchCache.clear();
    _searchCache[cacheKey] = unique;
    return unique;
  }

  Future<GtfsStopModel?> getStopById(String stopId) async {
    if (_stopByIdCache.containsKey(stopId)) return _stopByIdCache[stopId];
    final db = await dbHelper.database;
    if (db == null) return null;
    final rows = await db.query(
      DatabaseConstants.tableStops,
      where: 'stop_id = ?',
      whereArgs: [stopId],
      limit: 1,
    );
    final stop = rows.isEmpty ? null : GtfsStopModel.fromMap(rows.first);
    if (_stopByIdCache.length > 200) _stopByIdCache.clear();
    _stopByIdCache[stopId] = stop;
    return stop;
  }

  /// Returns distinct GTFS bus routes serving [stopName] (with optional sample
  /// departure time) using indexed SQLite joins and bounded in-memory caching.
  Future<List<GtfsStopRouteInfo>> getRoutesServingStop(
    String stopName, {
    int limit = 12,
  }) async {
    final key = stopName.trim().toLowerCase();
    if (key.isEmpty) return const [];
    final cached = _routesServingStopCache[key];
    if (cached != null) return cached;

    final db = await dbHelper.database;
    if (db == null) return const [];
    try {
      final rows = await db.rawQuery(
        '''
        SELECT DISTINCT r.route_id, r.route_short_name, r.route_long_name,
               MIN(st.departure_time) AS next_departure_time
        FROM stops s
        INNER JOIN stop_times st ON st.stop_id = s.stop_id
        INNER JOIN trips t ON t.trip_id = st.trip_id
        INNER JOIN routes r ON r.route_id = t.route_id
        WHERE LOWER(s.stop_name) = ?
        GROUP BY r.route_id, r.route_short_name, r.route_long_name
        ORDER BY r.route_short_name ASC
        LIMIT ?
        ''',
        [key, limit],
      );
      final result = rows
          .map(
            (r) => GtfsStopRouteInfo(
              routeId: r['route_id']?.toString() ?? '',
              routeShortName: r['route_short_name']?.toString() ?? '',
              routeLongName: r['route_long_name']?.toString() ?? '',
              nextDepartureTime: r['next_departure_time']?.toString(),
            ),
          )
          .where((e) => e.routeShortName.isNotEmpty)
          .toList(growable: false);
      if (_routesServingStopCache.length > 100) {
        _routesServingStopCache.clear();
      }
      _routesServingStopCache[key] = result;
      return result;
    } catch (_) {
      return const [];
    }
  }

  Future<List<GtfsStopModel>> findNearbyStops({
    required double latitude,
    required double longitude,
    double radiusMeters = 1000,
    int limit = 20,
  }) async {
    final db = await dbHelper.database;
    if (db == null) return const [];

    // ~0.01 deg ~ 1.11km bounding box for fast indexed SQL prefilter
    final degDelta = (radiusMeters / 111000.0) * 1.25;
    final rows = await db.query(
      DatabaseConstants.tableStops,
      where: 'stop_lat BETWEEN ? AND ? AND stop_lon BETWEEN ? AND ?',
      whereArgs: [
        latitude - degDelta,
        latitude + degDelta,
        longitude - degDelta,
        longitude + degDelta,
      ],
    );

    final matches = <GtfsStopModel>[];
    for (final row in rows) {
      final stop = GtfsStopModel.fromMap(row);
      final meters = DistanceCalculator.metersBetween(
        latitude,
        longitude,
        stop.stopLat,
        stop.stopLon,
      );
      if (meters <= radiusMeters) {
        matches.add(stop.copyWith(distanceMeters: meters));
      }
    }

    matches.sort(
      (a, b) => (a.distanceMeters ?? 0).compareTo(b.distanceMeters ?? 0),
    );
    return matches.take(limit).toList(growable: false);
  }
}
