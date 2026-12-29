import '../../../core/database/database_helper.dart';
import '../models/stop_time_model.dart';

class GtfsScheduleRepository {
  GtfsScheduleRepository({required this.dbHelper});

  final DatabaseHelper dbHelper;

  /// Returns ordered `stop_times` joined with `stops` for [tripId],
  /// optionally bounded between [minSequence] and [maxSequence].
  Future<List<GtfsStopTimeModel>> getStopTimesForTrip(
    String tripId, {
    int? minSequence,
    int? maxSequence,
  }) async {
    final db = await dbHelper.database;
    if (db == null) return const [];

    final buffer = StringBuffer('''
      SELECT st.trip_id, st.arrival_time, st.departure_time,
             st.arrival_seconds, st.departure_seconds,
             st.stop_id, st.stop_sequence,
             s.stop_name, s.stop_lat, s.stop_lon
      FROM stop_times st
      INNER JOIN stops s ON s.stop_id = st.stop_id
      WHERE st.trip_id = ?
    ''');
    final args = <Object>[tripId];
    if (minSequence != null) {
      buffer.write(' AND st.stop_sequence >= ?');
      args.add(minSequence);
    }
    if (maxSequence != null) {
      buffer.write(' AND st.stop_sequence <= ?');
      args.add(maxSequence);
    }
    buffer.write(' ORDER BY st.stop_sequence ASC');

    final rows = await db.rawQuery(buffer.toString(), args);
    return rows.map(GtfsStopTimeModel.fromMap).toList(growable: false);
  }
}
