import '../../../core/database/database_constants.dart';
import '../../../core/database/database_helper.dart';
import '../models/agency_model.dart';
import '../models/dataset_metadata_model.dart';

class GtfsTransitRepository {
  GtfsTransitRepository({required this.dbHelper});

  final DatabaseHelper dbHelper;

  Future<DatasetMetadataModel?> getActiveDatasetMetadata() async {
    final db = await dbHelper.database;
    if (db == null) return null;
    final rows = await db.query(
      DatabaseConstants.tableDatasetMetadata,
      where: 'status = ?',
      whereArgs: [DatabaseConstants.statusReady],
      orderBy: 'imported_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DatasetMetadataModel.fromMap(rows.first);
  }

  Future<List<GtfsAgencyModel>> getAgencies() async {
    final db = await dbHelper.database;
    if (db == null) return const [];
    final rows = await db.query(DatabaseConstants.tableAgencies);
    return rows.map(GtfsAgencyModel.fromMap).toList(growable: false);
  }

  String? get lastError => dbHelper.lastError;
}
