import '../../../core/database/database_constants.dart';
import '../../../core/database/database_helper.dart';
import '../models/route_model.dart';

class GtfsRouteRepository {
  GtfsRouteRepository({required this.dbHelper});

  final DatabaseHelper dbHelper;

  Future<List<GtfsRouteModel>> searchRoutes(String query, {int limit = 25}) async {
    final db = await dbHelper.database;
    if (db == null) return const [];
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      final rows = await db.query(
        DatabaseConstants.tableRoutes,
        orderBy: 'route_short_name ASC',
        limit: limit,
      );
      return rows.map(GtfsRouteModel.fromMap).toList(growable: false);
    }
    final pattern = '%$trimmed%';
    final rows = await db.query(
      DatabaseConstants.tableRoutes,
      where: 'route_short_name LIKE ? OR route_long_name LIKE ? OR route_desc LIKE ?',
      whereArgs: [pattern, pattern, pattern],
      orderBy: 'route_short_name ASC',
      limit: limit,
    );
    return rows.map(GtfsRouteModel.fromMap).toList(growable: false);
  }

  Future<GtfsRouteModel?> getRouteById(String routeId) async {
    final db = await dbHelper.database;
    if (db == null) return null;
    final rows = await db.query(
      DatabaseConstants.tableRoutes,
      where: 'route_id = ?',
      whereArgs: [routeId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return GtfsRouteModel.fromMap(rows.first);
  }
}
