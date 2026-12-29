import '../../../core/utils/distance_calculator.dart';
import '../models/stop_time_model.dart';
import '../repositories/schedule_repository.dart';
import '../repositories/trip_repository.dart';

class ScheduleService {
  ScheduleService({
    required GtfsTripRepository tripRepository,
    required GtfsScheduleRepository scheduleRepository,
  })  : _tripRepo = tripRepository,
        _scheduleRepo = scheduleRepository;

  final GtfsTripRepository _tripRepo;
  final GtfsScheduleRepository _scheduleRepo;

  Future<List<GtfsStopTimeModel>> getScheduledStopsForRoute(
    String routeId,
  ) async {
    final trips = await _tripRepo.getTripsForRoute(routeId, limit: 1);
    if (trips.isEmpty) return const [];
    return _scheduleRepo.getStopTimesForTrip(trips.first.tripId);
  }

  String formatArrivalTime(GtfsStopTimeModel stopTime) =>
      DistanceCalculator.formatGtfsTime(stopTime.arrivalSeconds);

  String formatDepartureTime(GtfsStopTimeModel stopTime) =>
      DistanceCalculator.formatGtfsTime(stopTime.departureSeconds);
}
