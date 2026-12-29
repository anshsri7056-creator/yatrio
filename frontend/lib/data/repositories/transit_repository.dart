import '../models/bus_route.dart';
import '../models/bus_status.dart';
import '../models/bus_stop.dart';
import '../models/city.dart';
import '../sources/mock_yatrio_data.dart';

/// Local fallback repository serving Delhi transit fixtures when GTFS DB is unavailable.
class TransitRepository {
  const TransitRepository();

  List<City> getCities() => MockYatrioData.cities;

  List<BusStop> getAllStops() => MockYatrioData.stops;

  List<BusRoute> getAllRoutes() => MockYatrioData.routes;

  /// Filters Delhi stops and landmarks case-insensitively by name or area.
  List<BusStop> searchStops(String query) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) {
      return MockYatrioData.stops.take(6).toList(growable: false);
    }
    return MockYatrioData.stops
        .where(
          (stop) =>
              stop.name.toLowerCase().contains(trimmed) ||
              stop.area.toLowerCase().contains(trimmed),
        )
        .toList(growable: false);
  }

  BusStop? getStopById(String stopId) {
    for (final stop in MockYatrioData.stops) {
      if (stop.id == stopId) return stop;
    }
    return null;
  }

  BusStop? findStopByName(String name) {
    final normalized = name.trim().toLowerCase();
    for (final stop in MockYatrioData.stops) {
      if (stop.name.toLowerCase() == normalized) return stop;
    }
    for (final stop in MockYatrioData.stops) {
      if (stop.name.toLowerCase().contains(normalized)) return stop;
    }
    return null;
  }

  /// Returns sample routes serving [destinationIdOrName].
  List<BusRoute> getRoutesForDestination(String destinationIdOrName) {
    final normalized = destinationIdOrName.trim().toLowerCase();
    if (normalized.isEmpty) return const [];

    final direct = MockYatrioData.routes
        .where((route) {
          return route.destinationStopId.toLowerCase() == normalized ||
              route.destinationStopName.toLowerCase() == normalized ||
              route.destinationStopName.toLowerCase().contains(normalized);
        })
        .toList(growable: false);

    if (direct.isNotEmpty) return direct;

    // Also match routes passing through an intermediate stop (unless Dwarka).
    if (normalized.contains('dwarka')) return const [];

    return MockYatrioData.routes
        .where((route) {
          return route.allStopNames.any(
            (stop) => stop.toLowerCase().contains(normalized),
          );
        })
        .toList(growable: false);
  }

  BusRoute? getRouteById(String routeId) {
    for (final route in MockYatrioData.routes) {
      if (route.id == routeId) return route;
    }
    return null;
  }

  /// Returns stops sorted by simulated distance from the traveller.
  List<BusStop> getNearbyStops() {
    final copy = List<BusStop>.from(MockYatrioData.stops);
    copy.sort((a, b) => a.distanceFromUserKm.compareTo(b.distanceFromUserKm));
    return copy;
  }

  /// Returns a deterministic simulated live status for [routeId] at [stepOffset].
  BusStatus getLiveBusStatus(String routeId, {int stepOffset = 0}) {
    final route = getRouteById(routeId) ?? MockYatrioData.routes.first;
    const simulatedStates = [
      (eta: 2, meters: 800, p1: 0.28, p2: 0.72, onTime: true),
      (eta: 1, meters: 450, p1: 0.36, p2: 0.78, onTime: true),
      (eta: 4, meters: 1200, p1: 0.48, p2: 0.84, onTime: true),
      (eta: 3, meters: 950, p1: 0.60, p2: 0.20, onTime: true),
      (eta: 5, meters: 1450, p1: 0.18, p2: 0.56, onTime: true),
    ];
    final state = simulatedStates[stepOffset % simulatedStates.length];
    final stopsLeft = (route.stopCount - (stepOffset % 4) - 2).clamp(
      1,
      route.stopCount,
    );
    final nextStopIndex = (1 + (stepOffset % 2)).clamp(
      0,
      route.keyStopNames.length - 1,
    );

    return BusStatus(
      routeId: route.id,
      busNumber: route.busNumber,
      isOnTime: state.onTime,
      etaMinutes: state.eta,
      distanceMeters: state.meters,
      primaryMarkerProgress: state.p1,
      secondaryMarkerProgress: state.p2,
      nextStopName: route.keyStopNames[nextStopIndex],
      stopsRemaining: stopsLeft,
    );
  }

  List<String> getSampleSchedule(String routeId) {
    final route = getRouteById(routeId);
    return route?.sampleDepartures ?? const [];
  }
}
