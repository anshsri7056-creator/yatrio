import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/database/database_helper.dart';
import '../../../models/navigation_model.dart';
import '../models/dataset_metadata_model.dart';
import '../models/offline_journey_option.dart';
import '../models/route_model.dart';
import '../models/stop_model.dart';
import '../repositories/gtfs_transit_repository.dart';
import '../repositories/route_repository.dart';
import '../repositories/schedule_repository.dart';
import '../repositories/stop_repository.dart';
import '../repositories/trip_repository.dart';
import '../services/nearest_stop_service.dart';
import '../services/offline_route_service.dart';
import '../services/offline_search_service.dart';

/// Primary offline GTFS provider backed by `transit.db` (SQLite).
class TransitProvider extends ChangeNotifier {
  TransitProvider({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper() {
    _transitRepo = GtfsTransitRepository(dbHelper: _dbHelper);
    _stopRepo = GtfsStopRepository(dbHelper: _dbHelper);
    _routeRepo = GtfsRouteRepository(dbHelper: _dbHelper);
    _tripRepo = GtfsTripRepository(dbHelper: _dbHelper);
    _scheduleRepo = GtfsScheduleRepository(dbHelper: _dbHelper);
    _searchService = OfflineSearchService(
      stopRepository: _stopRepo,
      routeRepository: _routeRepo,
    );
    _routeService = OfflineRouteService(
      dbHelper: _dbHelper,
      stopRepository: _stopRepo,
      scheduleRepository: _scheduleRepo,
    );
    _nearestService = NearestStopService(stopRepository: _stopRepo);
  }

  final DatabaseHelper _dbHelper;
  late final GtfsTransitRepository _transitRepo;
  late final GtfsStopRepository _stopRepo;
  late final GtfsRouteRepository _routeRepo;
  late final GtfsTripRepository _tripRepo;
  late final GtfsScheduleRepository _scheduleRepo;
  late final OfflineSearchService _searchService;
  late final OfflineRouteService _routeService;
  late final NearestStopService _nearestService;

  DatasetMetadataModel? _metadata;
  DatasetMetadataModel? get metadata => _metadata;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  bool get isDatasetReady => _metadata != null;
  String? get databaseError => _transitRepo.lastError;

  List<GtfsStopModel> _stopSuggestions = const [];
  List<GtfsStopModel> get stopSuggestions => _stopSuggestions;

  List<OfflineJourneyOption> _journeyOptions = const [];
  List<OfflineJourneyOption> get journeyOptions => _journeyOptions;

  List<LatLng> _activeShapePoints = const [];
  List<LatLng> get activeShapePoints => _activeShapePoints;

  bool _isSearching = false;
  bool get isSearching => _isSearching;

  /// Returns `true` if [selectedCityId] matches the imported GTFS dataset city.
  bool isCitySupportedByGtfs(String selectedCityId) {
    final meta = _metadata;
    if (meta == null) return false;
    return meta.cityName.trim().toLowerCase() ==
        selectedCityId.trim().toLowerCase();
  }

  Future<void> initialize() async {
    if (_isInitialized) return;
    _metadata = await _transitRepo.getActiveDatasetMetadata();
    _isInitialized = true;
    notifyListeners();
  }

  Future<List<GtfsStopModel>> searchStops(String query) async {
    if (!_isInitialized) await initialize();
    _stopSuggestions = await _searchService.searchStops(query);
    notifyListeners();
    return _stopSuggestions;
  }

  Future<List<GtfsRouteModel>> searchRoutes(String query) async {
    if (!_isInitialized) await initialize();
    return _searchService.searchRoutes(query);
  }

  Future<List<GtfsStopModel>> findNearestStops(
    double lat,
    double lon, {
    double radiusMeters = 1000,
  }) async {
    if (!_isInitialized) await initialize();
    return _nearestService.findNearestStops(
      latitude: lat,
      longitude: lon,
      radiusMeters: radiusMeters,
    );
  }

  Future<List<OfflineJourneyOption>> searchConnections({
    GtfsStopModel? originStop,
    LatLng? originCoords,
    required GtfsStopModel destinationStop,
    int? departureAfterSeconds,
    int? weekday,
    String? serviceDate,
  }) async {
    if (!_isInitialized) await initialize();
    _isSearching = true;
    notifyListeners();

    try {
      if (originStop != null) {
        _journeyOptions = await _routeService.findRoutesBetweenStops(
          origin: originStop,
          destination: destinationStop,
          departureAfterSeconds: departureAfterSeconds,
          weekday: weekday,
          serviceDate: serviceDate,
        );
      } else if (originCoords != null) {
        _journeyOptions = await _routeService.findRoutesFromCoordinates(
          originLat: originCoords.latitude,
          originLon: originCoords.longitude,
          destination: destinationStop,
          departureAfterSeconds: departureAfterSeconds,
          weekday: weekday,
          serviceDate: serviceDate,
        );
      } else {
        _journeyOptions = const [];
      }
      return _journeyOptions;
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  Future<List<LatLng>> loadShapeForTrip(String shapeId) async {
    final points = await _tripRepo.getShapePoints(shapeId);
    _activeShapePoints =
        points.map((p) => p.latLng).toList(growable: false);
    notifyListeners();
    return _activeShapePoints;
  }

  List<NavigationStop> buildNavigationStopsForLeg(GtfsJourneyLeg leg) {
    return leg.intermediateStops
        .asMap()
        .entries
        .map(
          (e) => NavigationStop(
            name: e.value.stopName,
            latitude: e.value.stopLat,
            longitude: e.value.stopLon,
            order: e.key + 1,
          ),
        )
        .toList(growable: false);
  }
}
