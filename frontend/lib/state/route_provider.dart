import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../core/database/database_constants.dart';
import '../core/database/database_helper.dart';
import '../core/errors/osm_exceptions.dart';
import '../data/models/location_model.dart';
import '../data/models/route_model.dart';
import '../data/repositories/route_repository.dart';
import '../features/offline_transit/repositories/schedule_repository.dart';
import '../features/offline_transit/repositories/stop_repository.dart';
import '../features/offline_transit/services/offline_route_service.dart';

/// Manages the selected destination and calculated route, silently falling back
/// to local static Delhi GTFS data in the background when live routing is unavailable.
class RouteProvider extends ChangeNotifier {
  RouteProvider({
    RouteRepository? routeRepository,
    OfflineRouteService? offlineRouteService,
    GtfsStopRepository? gtfsStopRepository,
    DatabaseHelper? dbHelper,
  })  : _routeRepository = routeRepository ?? RouteRepository(),
        _dbHelper = dbHelper ?? DatabaseHelper(),
        _gtfsStopRepo = gtfsStopRepository ??
            GtfsStopRepository(dbHelper: dbHelper ?? DatabaseHelper()),
        _offlineRouteService = offlineRouteService ??
            OfflineRouteService(
              dbHelper: dbHelper ?? DatabaseHelper(),
              stopRepository: GtfsStopRepository(dbHelper: dbHelper ?? DatabaseHelper()),
              scheduleRepository:
                  GtfsScheduleRepository(dbHelper: dbHelper ?? DatabaseHelper()),
            );

  final RouteRepository _routeRepository;
  final DatabaseHelper _dbHelper;
  final GtfsStopRepository _gtfsStopRepo;
  final OfflineRouteService _offlineRouteService;

  static const Distance _distance = Distance();

  LocationModel? _selectedDestination;
  LocationModel? get selectedDestination => _selectedDestination;

  OsmRouteModel? _activeRoute;
  OsmRouteModel? get activeRoute => _activeRoute;

  bool _isCalculating = false;
  bool get isCalculating => _isCalculating;

  String? _routeError;
  String? get routeError => _routeError;

  Future<void> setDestinationAndCalculateRoute({
    required LatLng origin,
    required LocationModel destination,
  }) async {
    _selectedDestination = destination;
    await calculateRoute(origin: origin, destination: destination.latLng);
  }

  Future<void> calculateRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    _isCalculating = true;
    _routeError = null;
    notifyListeners();

    try {
      _activeRoute = await _routeRepository.getRoute(
        origin: origin,
        destination: destination,
      );
    } on OsmException {
      // Silently fall back to static Delhi GTFS data without surfacing an error in UI.
      _activeRoute = await _buildStaticFallbackRoute(origin, destination);
      _routeError = null;
    } catch (_) {
      _activeRoute = await _buildStaticFallbackRoute(origin, destination);
      _routeError = null;
    } finally {
      _isCalculating = false;
      notifyListeners();
    }
  }

  Future<OsmRouteModel> _buildStaticFallbackRoute(
    LatLng origin,
    LatLng destination,
  ) async {
    try {
      final destStops = await _gtfsStopRepo.findNearbyStops(
        latitude: destination.latitude,
        longitude: destination.longitude,
        radiusMeters: 1500,
        limit: 1,
      );
      if (destStops.isNotEmpty) {
        final options = await _offlineRouteService.findRoutesFromCoordinates(
          originLat: origin.latitude,
          originLon: origin.longitude,
          destination: destStops.first,
          maxResults: 1,
        );
        if (options.isNotEmpty) {
          final opt = options.first;
          final pts = <LatLng>[];
          final db = await _dbHelper.database;
          for (final leg in opt.legs) {
            if (db != null && leg.shapeId.isNotEmpty) {
              final shapeRows = await db.query(
                DatabaseConstants.tableShapes,
                columns: ['shape_pt_lat', 'shape_pt_lon'],
                where: 'shape_id = ?',
                whereArgs: [leg.shapeId],
                orderBy: 'shape_pt_sequence ASC',
              );
              if (shapeRows.isNotEmpty) {
                pts.addAll(
                  shapeRows.map(
                    (r) => LatLng(
                      (r['shape_pt_lat'] as num).toDouble(),
                      (r['shape_pt_lon'] as num).toDouble(),
                    ),
                  ),
                );
                continue;
              }
            }
            pts.add(leg.boardingStop.latLng);
            pts.add(leg.alightingStop.latLng);
          }
          if (pts.length >= 2) {
            final dist = _distance.as(LengthUnit.Meter, origin, destination);
            return OsmRouteModel(
              origin: origin,
              destination: destination,
              polylinePoints: pts,
              distanceMeters: dist,
              durationSeconds: opt.totalDurationMinutes * 60.0,
              summary: 'Bus ${opt.summaryBusNumbers}',
            );
          }
        }
      }
    } catch (_) {}

    final distMeters = _distance.as(LengthUnit.Meter, origin, destination);
    return OsmRouteModel(
      origin: origin,
      destination: destination,
      polylinePoints: [origin, destination],
      distanceMeters: distMeters,
      durationSeconds: (distMeters / 6.5).clamp(60.0, 86400.0),
      summary: 'Delhi Static Route',
    );
  }

  void clearRoute() {
    _selectedDestination = null;
    _activeRoute = null;
    _routeError = null;
    notifyListeners();
  }
}
