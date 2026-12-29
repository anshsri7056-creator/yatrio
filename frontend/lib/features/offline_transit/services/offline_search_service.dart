import '../models/route_model.dart';
import '../models/stop_model.dart';
import '../repositories/route_repository.dart';
import '../repositories/stop_repository.dart';

class OfflineSearchService {
  OfflineSearchService({
    required GtfsStopRepository stopRepository,
    required GtfsRouteRepository routeRepository,
  })  : _stopRepo = stopRepository,
        _routeRepo = routeRepository;

  final GtfsStopRepository _stopRepo;
  final GtfsRouteRepository _routeRepo;

  Future<List<GtfsStopModel>> searchStops(String query, {int limit = 25}) =>
      _stopRepo.searchStops(query, limit: limit);

  Future<List<GtfsRouteModel>> searchRoutes(String query, {int limit = 25}) =>
      _routeRepo.searchRoutes(query, limit: limit);
}
