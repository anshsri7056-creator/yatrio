import '../../../core/database/database_constants.dart';
import '../../../core/database/database_helper.dart';
import '../models/shape_model.dart';
import '../models/trip_model.dart';

class GtfsTripRepository {
  GtfsTripRepository({required this.dbHelper});

  final DatabaseHelper dbHelper;

  Future<List<GtfsTripModel>> getTripsForRoute(
    String routeId, {
    int limit = 20,
  }) async {
    final db = await dbHelper.database;
    if (db == null) return const [];
    final rows = await db.query(
      DatabaseConstants.tableTrips,
      where: 'route_id = ?',
      whereArgs: [routeId],
      limit: limit,
    );
    return rows.map(GtfsTripModel.fromMap).toList(growable: false);
  }

  Future<List<GtfsShapePointModel>> getShapePoints(String shapeId) async {
    if (shapeId.trim().isEmpty) return const [];
    final db = await dbHelper.database;
    if (db == null) return const [];
    final rows = await db.query(
      DatabaseConstants.tableShapes,
      where: 'shape_id = ?',
      whereArgs: [shapeId],
      orderBy: 'shape_pt_sequence ASC',
    );
    return rows.map(GtfsShapePointModel.fromMap).toList(growable: false);
  }
}
