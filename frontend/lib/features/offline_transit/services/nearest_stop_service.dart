import '../models/stop_model.dart';
import '../repositories/stop_repository.dart';

class NearestStopService {
  NearestStopService({required GtfsStopRepository stopRepository})
      : _stopRepo = stopRepository;

  final GtfsStopRepository _stopRepo;

  Future<List<GtfsStopModel>> findNearestStops({
    required double latitude,
    required double longitude,
    double radiusMeters = 1000,
  }) {
    return _stopRepo.findNearbyStops(
      latitude: latitude,
      longitude: longitude,
      radiusMeters: radiusMeters,
    );
  }
}
