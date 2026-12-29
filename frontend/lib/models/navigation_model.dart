import 'package:latlong2/latlong.dart';

/// Configurable distance thresholds (in meters) for Sathi's voice announcements.
class NavigationThresholds {
  const NavigationThresholds({
    this.earlyStopMeters = 500,
    this.approachingStopMeters = 200,
    this.immediateStopMeters = 50,
    this.destinationApproachingMeters = 200,
    this.destinationReachedMeters = 40,
    this.passedStopResetMeters = 80,
  });

  final double earlyStopMeters;
  final double approachingStopMeters;
  final double immediateStopMeters;
  final double destinationApproachingMeters;
  final double destinationReachedMeters;
  final double passedStopResetMeters;
}

class NavigationStop {
  const NavigationStop({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.order,
    this.osmId = 0,
  });

  final String name;
  final double latitude;
  final double longitude;
  final int order;
  final int osmId;

  LatLng get latLng => LatLng(latitude, longitude);
}

enum AnnouncementType {
  started,
  earlyStop,
  approachingStop,
  immediateStop,
  approachingDestination,
  destinationReached,
  routeChanged,
  info,
}

class NavigationAnnouncement {
  const NavigationAnnouncement({
    required this.message,
    required this.type,
    required this.timestamp,
    this.stopName,
  });

  final String message;
  final AnnouncementType type;
  final DateTime timestamp;
  final String? stopName;
}

enum NavigationMode { live, demo }

class ActiveNavigationSnapshot {
  const ActiveNavigationSnapshot({
    required this.originName,
    required this.origin,
    required this.destinationName,
    required this.destination,
    required this.stops,
    required this.currentStopIndex,
    required this.distanceToNextStopMeters,
    required this.remainingDistanceMeters,
    required this.estimatedRemainingSeconds,
    this.mode = NavigationMode.live,
    this.currentPosition,
    this.currentPolylineIndex = 0,
    this.totalPolylinePoints = 0,
    this.filteredAccuracyMeters,
    this.rejectedFixCount = 0,
    this.isPaused = false,
    this.isDestinationReached = false,
    this.lastAnnouncement,
  });

  final String originName;
  final LatLng origin;
  final String destinationName;
  final LatLng destination;
  final List<NavigationStop> stops;
  final int currentStopIndex;
  final double distanceToNextStopMeters;
  final double remainingDistanceMeters;
  final double estimatedRemainingSeconds;
  final NavigationMode mode;
  final LatLng? currentPosition;
  final int currentPolylineIndex;
  final int totalPolylinePoints;
  final double? filteredAccuracyMeters;
  final int rejectedFixCount;
  final bool isPaused;
  final bool isDestinationReached;
  final NavigationAnnouncement? lastAnnouncement;

  ActiveNavigationSnapshot copyWith({
    int? currentStopIndex,
    double? distanceToNextStopMeters,
    double? remainingDistanceMeters,
    double? estimatedRemainingSeconds,
    NavigationMode? mode,
    LatLng? currentPosition,
    int? currentPolylineIndex,
    int? totalPolylinePoints,
    double? filteredAccuracyMeters,
    int? rejectedFixCount,
    bool? isPaused,
    bool? isDestinationReached,
    NavigationAnnouncement? lastAnnouncement,
  }) {
    return ActiveNavigationSnapshot(
      originName: originName,
      origin: origin,
      destinationName: destinationName,
      destination: destination,
      stops: stops,
      currentStopIndex: currentStopIndex ?? this.currentStopIndex,
      distanceToNextStopMeters:
          distanceToNextStopMeters ?? this.distanceToNextStopMeters,
      remainingDistanceMeters:
          remainingDistanceMeters ?? this.remainingDistanceMeters,
      estimatedRemainingSeconds:
          estimatedRemainingSeconds ?? this.estimatedRemainingSeconds,
      mode: mode ?? this.mode,
      currentPosition: currentPosition ?? this.currentPosition,
      currentPolylineIndex: currentPolylineIndex ?? this.currentPolylineIndex,
      totalPolylinePoints: totalPolylinePoints ?? this.totalPolylinePoints,
      filteredAccuracyMeters:
          filteredAccuracyMeters ?? this.filteredAccuracyMeters,
      rejectedFixCount: rejectedFixCount ?? this.rejectedFixCount,
      isPaused: isPaused ?? this.isPaused,
      isDestinationReached: isDestinationReached ?? this.isDestinationReached,
      lastAnnouncement: lastAnnouncement ?? this.lastAnnouncement,
    );
  }

  NavigationStop? get nextStop =>
      (currentStopIndex >= 0 && currentStopIndex < stops.length)
          ? stops[currentStopIndex]
          : null;
}
