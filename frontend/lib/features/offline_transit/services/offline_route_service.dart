import '../../../core/constants/dataset_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/distance_calculator.dart';
import '../models/offline_journey_option.dart';
import '../models/stop_model.dart';
import '../repositories/schedule_repository.dart';
import '../repositories/stop_repository.dart';

/// Sequence-verified offline GTFS route-search algorithm supporting direct
/// and 1-transfer bus connections.
class OfflineRouteService {
  OfflineRouteService({
    required this.dbHelper,
    required GtfsStopRepository stopRepository,
    required GtfsScheduleRepository scheduleRepository,
  })  : _stopRepo = stopRepository,
        _scheduleRepo = scheduleRepository;

  final DatabaseHelper dbHelper;
  final GtfsStopRepository _stopRepo;
  final GtfsScheduleRepository _scheduleRepo;

  Future<List<OfflineJourneyOption>> findRoutesBetweenStops({
    required GtfsStopModel origin,
    required GtfsStopModel destination,
    int? departureAfterSeconds,
    int? weekday,
    String? serviceDate,
    int maxResults = 8,
  }) async {
    if (origin.stopId == destination.stopId) return const [];
    final db = await dbHelper.database;
    if (db == null) return const [];

    final direct = await _findDirectConnections(
      origin: origin,
      destination: destination,
      departureAfterSeconds: departureAfterSeconds,
      weekday: weekday,
      serviceDate: serviceDate,
      limit: maxResults,
    );

    if (direct.length >= maxResults) {
      return sortJourneyOptions(direct);
    }

    final remaining = maxResults - direct.length;
    final transfers = await _findOneTransferConnections(
      origin: origin,
      destination: destination,
      departureAfterSeconds: departureAfterSeconds,
      weekday: weekday,
      serviceDate: serviceDate,
      limit: remaining,
    );

    return sortJourneyOptions([...direct, ...transfers]);
  }

  /// Sorts journey options by: (1) fewer transfers, (2) earlier arrival, (3) shorter duration.
  static List<OfflineJourneyOption> sortJourneyOptions(
    List<OfflineJourneyOption> options,
  ) {
    final sorted = List<OfflineJourneyOption>.from(options);
    sorted.sort((a, b) {
      final xferCmp = a.transferCount.compareTo(b.transferCount);
      if (xferCmp != 0) return xferCmp;
      final aArr = a.legs.isEmpty ? 0 : a.legs.last.arrivalSeconds;
      final bArr = b.legs.isEmpty ? 0 : b.legs.last.arrivalSeconds;
      final arrCmp = aArr.compareTo(bArr);
      if (arrCmp != 0) return arrCmp;
      return a.totalDurationMinutes.compareTo(b.totalDurationMinutes);
    });
    return sorted;
  }

  Future<List<OfflineJourneyOption>> findRoutesFromCoordinates({
    required double originLat,
    required double originLon,
    required GtfsStopModel destination,
    int? departureAfterSeconds,
    int? weekday,
    String? serviceDate,
    int maxResults = 8,
  }) async {
    final nearbyOriginStops = await _stopRepo.findNearbyStops(
      latitude: originLat,
      longitude: originLon,
      radiusMeters: DatasetConstants.maxWalkingRadiusMeters,
      limit: 5,
    );
    if (nearbyOriginStops.isEmpty) return const [];

    final options = <OfflineJourneyOption>[];
    final seenRoutes = <String>{};

    for (final originStop in nearbyOriginStops) {
      final walkMeters = originStop.distanceMeters ??
          DistanceCalculator.metersBetween(
            originLat,
            originLon,
            originStop.stopLat,
            originStop.stopLon,
          );
      final found = await findRoutesBetweenStops(
        origin: originStop,
        destination: destination,
        departureAfterSeconds: departureAfterSeconds,
        weekday: weekday,
        serviceDate: serviceDate,
        maxResults: maxResults,
      );
      for (final opt in found) {
        final key = opt.legs.map((l) => l.routeId).join('>');
        if (seenRoutes.add(key)) {
          options.add(
            OfflineJourneyOption(legs: opt.legs, walkingMeters: walkMeters),
          );
        }
      }
      if (options.length >= maxResults) break;
    }

    options.sort(
      (a, b) => a.totalDurationMinutes.compareTo(b.totalDurationMinutes),
    );
    return options.take(maxResults).toList(growable: false);
  }

  Future<List<OfflineJourneyOption>> _findDirectConnections({
    required GtfsStopModel origin,
    required GtfsStopModel destination,
    int? departureAfterSeconds,
    int? weekday,
    String? serviceDate,
    required int limit,
  }) async {
    final db = await dbHelper.database;
    if (db == null) return const [];

    final weekdayClause = _weekdayClause(weekday);
    final dateClause = _dateClause(serviceDate);
    final timeClause = departureAfterSeconds != null
        ? 'AND s1.departure_seconds >= ?'
        : '';

    final args = <Object>[
      origin.stopId,
      destination.stopId,
      if (serviceDate != null && serviceDate.isNotEmpty) ...[
        serviceDate,
        serviceDate,
      ],
      ?departureAfterSeconds,
      limit * 3,
    ];

    final rows = await db.rawQuery('''
      SELECT t.trip_id, t.route_id, t.shape_id, t.trip_headsign,
             r.route_short_name, r.route_long_name,
             COALESCE(a.agency_name, '') AS agency_name,
             s1.stop_sequence AS start_seq, s1.departure_seconds AS dep_sec,
             s2.stop_sequence AS end_seq, s2.arrival_seconds AS arr_sec
      FROM stop_times s1
      INNER JOIN stop_times s2
        ON s1.trip_id = s2.trip_id AND s1.stop_sequence < s2.stop_sequence
      INNER JOIN trips t ON t.trip_id = s1.trip_id
      INNER JOIN routes r ON r.route_id = t.route_id
      LEFT JOIN agencies a ON a.agency_id = r.agency_id
      INNER JOIN service_calendar c ON c.service_id = t.service_id
      WHERE s1.stop_id = ?
        AND s2.stop_id = ?
        $weekdayClause
        $dateClause
        $timeClause
      ORDER BY s2.arrival_seconds ASC, s1.departure_seconds ASC
      LIMIT ?
    ''', args);

    final results = <OfflineJourneyOption>[];
    final seenRouteIds = <String>{};

    for (final row in rows) {
      final routeId = row['route_id']?.toString() ?? '';
      if (routeId.isEmpty || !seenRouteIds.add(routeId)) continue;

      final tripId = row['trip_id']?.toString() ?? '';
      final startSeq = (row['start_seq'] as num).toInt();
      final endSeq = (row['end_seq'] as num).toInt();
      final intermediate = await _scheduleRepo.getStopTimesForTrip(
        tripId,
        minSequence: startSeq,
        maxSequence: endSeq,
      );

      results.add(
        OfflineJourneyOption(
          legs: [
            GtfsJourneyLeg(
              routeId: routeId,
              routeShortName: row['route_short_name']?.toString() ?? routeId,
              routeLongName: row['route_long_name']?.toString() ?? '',
              agencyName: row['agency_name']?.toString() ?? '',
              tripHeadsign: row['trip_headsign']?.toString() ?? '',
              tripId: tripId,
              shapeId: row['shape_id']?.toString() ?? '',
              boardingStop: origin,
              alightingStop: destination,
              departureSeconds: (row['dep_sec'] as num).toInt(),
              arrivalSeconds: (row['arr_sec'] as num).toInt(),
              intermediateStops: intermediate,
            ),
          ],
        ),
      );
      if (results.length >= limit) break;
    }

    return results;
  }

  Future<List<OfflineJourneyOption>> _findOneTransferConnections({
    required GtfsStopModel origin,
    required GtfsStopModel destination,
    int? departureAfterSeconds,
    int? weekday,
    String? serviceDate,
    required int limit,
  }) async {
    if (limit <= 0) return const [];
    final db = await dbHelper.database;
    if (db == null) return const [];

    final weekdayClause1 = _weekdayClause(weekday, alias: 'c1');
    final weekdayClause2 = _weekdayClause(weekday, alias: 'c2');
    final dateClause1 = _dateClause(serviceDate, alias: 'c1');
    final dateClause2 = _dateClause(serviceDate, alias: 'c2');
    final timeClause = departureAfterSeconds != null
        ? 'AND a1.departure_seconds >= ?'
        : '';

    final rows = await db.rawQuery('''
      WITH origin_trips AS (
        SELECT t1.trip_id AS trip1_id, t1.route_id AS route1_id, t1.shape_id AS shape1_id,
               t1.trip_headsign AS headsign1,
               r1.route_short_name AS route1_short, r1.route_long_name AS route1_long,
               COALESCE(ag1.agency_name, '') AS agency1_name,
               a1.stop_sequence AS leg1_start_seq, a1.departure_seconds AS leg1_dep
        FROM stop_times a1
        INNER JOIN trips t1 ON t1.trip_id = a1.trip_id
        INNER JOIN routes r1 ON r1.route_id = t1.route_id
        LEFT JOIN agencies ag1 ON ag1.agency_id = r1.agency_id
        INNER JOIN service_calendar c1 ON c1.service_id = t1.service_id
        WHERE a1.stop_id = ?
          $weekdayClause1
          $dateClause1
          $timeClause
        ORDER BY a1.departure_seconds ASC
        LIMIT 40
      ),
      dest_trips AS (
        SELECT t2.trip_id AS trip2_id, t2.route_id AS route2_id, t2.shape_id AS shape2_id,
               t2.trip_headsign AS headsign2,
               r2.route_short_name AS route2_short, r2.route_long_name AS route2_long,
               COALESCE(ag2.agency_name, '') AS agency2_name,
               b2.stop_sequence AS leg2_end_seq, b2.arrival_seconds AS leg2_arr
        FROM stop_times b2
        INNER JOIN trips t2 ON t2.trip_id = b2.trip_id
        INNER JOIN routes r2 ON r2.route_id = t2.route_id
        LEFT JOIN agencies ag2 ON ag2.agency_id = r2.agency_id
        INNER JOIN service_calendar c2 ON c2.service_id = t2.service_id
        WHERE b2.stop_id = ?
          $weekdayClause2
          $dateClause2
        ORDER BY b2.arrival_seconds ASC
        LIMIT 40
      )
      SELECT ot.trip1_id, ot.route1_id, ot.shape1_id, ot.headsign1,
             ot.route1_short, ot.route1_long, ot.agency1_name,
             ot.leg1_start_seq, ot.leg1_dep,
             x1.stop_sequence AS leg1_end_seq, x1.arrival_seconds AS leg1_arr,
             st.stop_id AS xfer_id, st.stop_name AS xfer_name,
             st.stop_lat AS xfer_lat, st.stop_lon AS xfer_lon,
             dt.trip2_id, dt.route2_id, dt.shape2_id, dt.headsign2,
             dt.route2_short, dt.route2_long, dt.agency2_name,
             x2.stop_sequence AS leg2_start_seq, x2.departure_seconds AS leg2_dep,
             dt.leg2_end_seq, dt.leg2_arr
      FROM origin_trips ot
      INNER JOIN stop_times x1
        ON x1.trip_id = ot.trip1_id AND x1.stop_sequence > ot.leg1_start_seq
      INNER JOIN stop_times x2
        ON x2.stop_id = x1.stop_id
       AND x2.departure_seconds >= x1.arrival_seconds + 180
       AND x2.departure_seconds <= x1.arrival_seconds + ?
      INNER JOIN dest_trips dt
        ON dt.trip2_id = x2.trip_id AND x2.stop_sequence < dt.leg2_end_seq
      INNER JOIN stops st ON st.stop_id = x1.stop_id
      WHERE ot.route1_id != dt.route2_id
      ORDER BY dt.leg2_arr ASC
      LIMIT ?
    ''', [
      origin.stopId,
      if (serviceDate != null && serviceDate.isNotEmpty) ...[
        serviceDate,
        serviceDate,
      ],
      ?departureAfterSeconds,
      destination.stopId,
      if (serviceDate != null && serviceDate.isNotEmpty) ...[
        serviceDate,
        serviceDate,
      ],
      DatasetConstants.maxTransferWaitSeconds,
      limit,
    ]);

    final results = <OfflineJourneyOption>[];
    for (final row in rows) {
      final xferStop = GtfsStopModel(
        stopId: row['xfer_id']?.toString() ?? '',
        stopName: row['xfer_name']?.toString() ?? 'Transfer Stop',
        stopLat: (row['xfer_lat'] as num).toDouble(),
        stopLon: (row['xfer_lon'] as num).toDouble(),
      );

      final leg1Stops = await _scheduleRepo.getStopTimesForTrip(
        row['trip1_id']?.toString() ?? '',
        minSequence: (row['leg1_start_seq'] as num).toInt(),
        maxSequence: (row['leg1_end_seq'] as num).toInt(),
      );
      final leg2Stops = await _scheduleRepo.getStopTimesForTrip(
        row['trip2_id']?.toString() ?? '',
        minSequence: (row['leg2_start_seq'] as num).toInt(),
        maxSequence: (row['leg2_end_seq'] as num).toInt(),
      );

      results.add(
        OfflineJourneyOption(
          legs: [
            GtfsJourneyLeg(
              routeId: row['route1_id']?.toString() ?? '',
              routeShortName: row['route1_short']?.toString() ?? '',
              routeLongName: row['route1_long']?.toString() ?? '',
              agencyName: row['agency1_name']?.toString() ?? '',
              tripHeadsign: row['headsign1']?.toString() ?? '',
              tripId: row['trip1_id']?.toString() ?? '',
              shapeId: row['shape1_id']?.toString() ?? '',
              boardingStop: origin,
              alightingStop: xferStop,
              departureSeconds: (row['leg1_dep'] as num).toInt(),
              arrivalSeconds: (row['leg1_arr'] as num).toInt(),
              intermediateStops: leg1Stops,
            ),
            GtfsJourneyLeg(
              routeId: row['route2_id']?.toString() ?? '',
              routeShortName: row['route2_short']?.toString() ?? '',
              routeLongName: row['route2_long']?.toString() ?? '',
              agencyName: row['agency2_name']?.toString() ?? '',
              tripHeadsign: row['headsign2']?.toString() ?? '',
              tripId: row['trip2_id']?.toString() ?? '',
              shapeId: row['shape2_id']?.toString() ?? '',
              boardingStop: xferStop,
              alightingStop: destination,
              departureSeconds: (row['leg2_dep'] as num).toInt(),
              arrivalSeconds: (row['leg2_arr'] as num).toInt(),
              intermediateStops: leg2Stops,
            ),
          ],
        ),
      );
    }
    return results;
  }

  String _dateClause(String? serviceDate, {String alias = 'c'}) {
    if (serviceDate == null || serviceDate.trim().isEmpty) return '';
    return 'AND $alias.start_date <= ? AND $alias.end_date >= ?';
  }

  String _weekdayClause(int? weekday, {String alias = 'c'}) {
    if (weekday == null) return '';
    final col = switch (weekday) {
      DateTime.monday => 'monday',
      DateTime.tuesday => 'tuesday',
      DateTime.wednesday => 'wednesday',
      DateTime.thursday => 'thursday',
      DateTime.friday => 'friday',
      DateTime.saturday => 'saturday',
      DateTime.sunday => 'sunday',
      _ => '',
    };
    if (col.isEmpty) return '';
    return 'AND $alias.$col = 1';
  }
}
