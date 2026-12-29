/// Simulated live status snapshot for a bus route.
class BusStatus {
  const BusStatus({
    required this.routeId,
    required this.busNumber,
    required this.isOnTime,
    required this.etaMinutes,
    required this.distanceMeters,
    required this.primaryMarkerProgress,
    required this.secondaryMarkerProgress,
    required this.nextStopName,
    required this.stopsRemaining,
  });

  final String routeId;
  final String busNumber;
  final bool isOnTime;
  final int etaMinutes;
  final int distanceMeters;
  final double primaryMarkerProgress;
  final double secondaryMarkerProgress;
  final String nextStopName;
  final int stopsRemaining;
}
