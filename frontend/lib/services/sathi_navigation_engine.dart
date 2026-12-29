import 'package:latlong2/latlong.dart';

import '../models/navigation_model.dart';
import 'sathi_voice_service.dart';

class SathiEngineEvent {
  const SathiEngineEvent({
    required this.snapshot,
    this.announcement,
    this.priority = VoicePriority.normal,
    this.routeDeviated = false,
  });

  final ActiveNavigationSnapshot snapshot;
  final NavigationAnnouncement? announcement;
  final VoicePriority priority;
  final bool routeDeviated;
}

/// Event-driven GPS navigation engine for Sathi with accuracy filtering,
/// configurable stop thresholds, passed-stop detection, and route deviation alerts.
class SathiNavigationEngine {
  SathiNavigationEngine({
    this.thresholds = const NavigationThresholds(),
    this.maxGpsAccuracyMeters = 35.0,
    this.deviationThresholdMeters = 120.0,
    this.consecutiveDeviationTrigger = 2,
  });

  final NavigationThresholds thresholds;
  final double maxGpsAccuracyMeters;
  final double deviationThresholdMeters;
  final int consecutiveDeviationTrigger;

  static const Distance _distance = Distance();
  final Set<String> _announcedKeys = <String>{};
  double? _closestDistanceToCurrentStop;
  int _consecutiveOffRouteFixes = 0;

  void reset() {
    _announcedKeys.clear();
    _closestDistanceToCurrentStop = null;
    _consecutiveOffRouteFixes = 0;
  }

  NavigationAnnouncement buildStartAnnouncement({String languageCode = 'en'}) {
    final msg = languageCode == 'hi'
        ? 'नमस्ते! मैं साथी हूँ। आपकी यात्रा शुरू हो गई है। मैं आपको गंतव्य तक मार्गदर्शन करूँगा।'
        : 'Hello! I am Sathi. Your journey has started. I will guide you to your destination.';
    return NavigationAnnouncement(
      message: msg,
      type: AnnouncementType.started,
      timestamp: DateTime.now(),
    );
  }

  NavigationAnnouncement buildRouteChangedAnnouncement({String languageCode = 'en'}) {
    final msg = languageCode == 'hi'
        ? 'आपका रूट बदल गया है। मैं आपके नेविगेशन निर्देश अपडेट कर रहा हूँ।'
        : 'Your route has changed. I am updating your navigation instructions.';
    return NavigationAnnouncement(
      message: msg,
      type: AnnouncementType.routeChanged,
      timestamp: DateTime.now(),
    );
  }

  /// Computes a human-readable compass/relative direction from [from] to [to].
  static String relativeDirectionLabel(LatLng from, LatLng to) {
    final bearing = _distance.bearing(from, to);
    final normalized = (bearing + 360) % 360;
    const dirs = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    return dirs[((normalized + 22.5) ~/ 45) % 8];
  }

  /// Processes a GPS update against the active journey and optional route polyline.
  SathiEngineEvent processGpsUpdate({
    required LatLng userPosition,
    required ActiveNavigationSnapshot snapshot,
    List<LatLng> routePolyline = const [],
    double? accuracyMeters,
    String languageCode = 'en',
  }) {
    if (snapshot.isPaused || snapshot.isDestinationReached) {
      return SathiEngineEvent(snapshot: snapshot);
    }

    // Ignore low-accuracy GPS spikes to prevent false stop/deviation triggers.
    if (accuracyMeters != null && accuracyMeters > maxGpsAccuracyMeters) {
      return SathiEngineEvent(snapshot: snapshot);
    }

    final remainingMeters =
        _distance.as(LengthUnit.Meter, userPosition, snapshot.destination);
    final estSeconds = (remainingMeters / 7.5).clamp(0.0, 86400.0);

    // 1. Destination reached
    if (remainingMeters <= thresholds.destinationReachedMeters &&
        _announcedKeys.add('dest_reached')) {
      final msg = languageCode == 'hi'
          ? 'आप अपने गंतव्य पर पहुँच गए हैं। यात्रियो के साथ यात्रा करने के लिए धन्यवाद।'
          : 'You have reached your destination. Thank you for travelling with Yatrio.';
      final ann = NavigationAnnouncement(
        message: msg,
        type: AnnouncementType.destinationReached,
        timestamp: DateTime.now(),
        stopName: snapshot.destinationName,
      );
      return SathiEngineEvent(
        snapshot: ActiveNavigationSnapshot(
          originName: snapshot.originName,
          origin: snapshot.origin,
          destinationName: snapshot.destinationName,
          destination: snapshot.destination,
          stops: snapshot.stops,
          currentStopIndex: snapshot.stops.length,
          distanceToNextStopMeters: 0,
          remainingDistanceMeters: remainingMeters,
          estimatedRemainingSeconds: 0,
          isDestinationReached: true,
          lastAnnouncement: ann,
        ),
        announcement: ann,
        priority: VoicePriority.high,
      );
    }

    // 2. Destination approaching
    if (remainingMeters <= thresholds.destinationApproachingMeters &&
        _announcedKeys.add('dest_approaching')) {
      final msg = languageCode == 'hi'
          ? 'आपका गंतव्य पास आ रहा है। कृपया उतरने की तैयारी करें।'
          : 'Your destination is nearby. Please prepare to get off.';
      final ann = NavigationAnnouncement(
        message: msg,
        type: AnnouncementType.approachingDestination,
        timestamp: DateTime.now(),
        stopName: snapshot.destinationName,
      );
      return SathiEngineEvent(
        snapshot: ActiveNavigationSnapshot(
          originName: snapshot.originName,
          origin: snapshot.origin,
          destinationName: snapshot.destinationName,
          destination: snapshot.destination,
          stops: snapshot.stops,
          currentStopIndex: snapshot.currentStopIndex,
          distanceToNextStopMeters: remainingMeters,
          remainingDistanceMeters: remainingMeters,
          estimatedRemainingSeconds: estSeconds,
          lastAnnouncement: ann,
        ),
        announcement: ann,
        priority: VoicePriority.high,
      );
    }

    // 3. Route deviation detection (requires consecutive off-route GPS fixes)
    if (routePolyline.length >= 2) {
      final minDistToRoute = _minDistanceToPolyline(userPosition, routePolyline);
      if (minDistToRoute > deviationThresholdMeters) {
        _consecutiveOffRouteFixes++;
        if (_consecutiveOffRouteFixes >= consecutiveDeviationTrigger &&
            _announcedKeys.add('deviation_${_consecutiveOffRouteFixes ~/ 3}')) {
          final msg = languageCode == 'hi'
              ? 'आप तय रूट से दूर जा रहे हैं। मैं वैकल्पिक रास्ता देख रहा हूँ।'
              : 'You appear to have moved away from your planned route. I am checking an alternative.';
          final ann = NavigationAnnouncement(
            message: msg,
            type: AnnouncementType.routeChanged,
            timestamp: DateTime.now(),
          );
          return SathiEngineEvent(
            snapshot: ActiveNavigationSnapshot(
              originName: snapshot.originName,
              origin: snapshot.origin,
              destinationName: snapshot.destinationName,
              destination: snapshot.destination,
              stops: snapshot.stops,
              currentStopIndex: snapshot.currentStopIndex,
              distanceToNextStopMeters: snapshot.distanceToNextStopMeters,
              remainingDistanceMeters: remainingMeters,
              estimatedRemainingSeconds: estSeconds,
              lastAnnouncement: ann,
            ),
            announcement: ann,
            priority: VoicePriority.high,
            routeDeviated: true,
          );
        }
      } else {
        _consecutiveOffRouteFixes = 0;
      }
    }

    // 4. Ordered stop progression & distance threshold announcements
    var stopIndex = snapshot.currentStopIndex;
    if (stopIndex < snapshot.stops.length) {
      final currentStop = snapshot.stops[stopIndex];
      var distToStop = _distance.as(LengthUnit.Meter, userPosition, currentStop.latLng);

      final prevClosest = _closestDistanceToCurrentStop;
      if (prevClosest == null || distToStop < prevClosest) {
        _closestDistanceToCurrentStop = distToStop;
      } else if (prevClosest <= thresholds.passedStopResetMeters &&
          distToStop > prevClosest + 35) {
        stopIndex++;
        _closestDistanceToCurrentStop = null;
        if (stopIndex < snapshot.stops.length) {
          distToStop = _distance.as(
            LengthUnit.Meter,
            userPosition,
            snapshot.stops[stopIndex].latLng,
          );
          _closestDistanceToCurrentStop = distToStop;
        }
      }

      if (stopIndex < snapshot.stops.length) {
        final target = snapshot.stops[stopIndex];
        NavigationAnnouncement? ann;
        var priority = VoicePriority.normal;

        if (distToStop <= thresholds.immediateStopMeters &&
            _announcedKeys.add('stop_${stopIndex}_50')) {
          priority = VoicePriority.high;
          ann = NavigationAnnouncement(
            message: languageCode == 'hi'
                ? 'आप ${target.name} बस स्टॉप पर पहुँच रहे हैं।'
                : 'You are approaching ${target.name} bus stop.',
            type: AnnouncementType.immediateStop,
            timestamp: DateTime.now(),
            stopName: target.name,
          );
        } else if (distToStop <= thresholds.approachingStopMeters &&
            _announcedKeys.add('stop_${stopIndex}_200')) {
          ann = NavigationAnnouncement(
            message: languageCode == 'hi'
                ? 'आपका अगला बस स्टॉप ${target.name} है। कृपया तैयार हो जाएँ।'
                : 'Your next bus stop is ${target.name}. Please get ready.',
            type: AnnouncementType.approachingStop,
            timestamp: DateTime.now(),
            stopName: target.name,
          );
        } else if (distToStop <= thresholds.earlyStopMeters &&
            _announcedKeys.add('stop_${stopIndex}_500')) {
          priority = VoicePriority.low;
          ann = NavigationAnnouncement(
            message: languageCode == 'hi'
                ? 'आगे ${target.name} बस स्टॉप 500 मीटर दूर है।'
                : 'Upcoming bus stop: ${target.name} is 500 metres ahead.',
            type: AnnouncementType.earlyStop,
            timestamp: DateTime.now(),
            stopName: target.name,
          );
        }

        return SathiEngineEvent(
          snapshot: ActiveNavigationSnapshot(
            originName: snapshot.originName,
            origin: snapshot.origin,
            destinationName: snapshot.destinationName,
            destination: snapshot.destination,
            stops: snapshot.stops,
            currentStopIndex: stopIndex,
            distanceToNextStopMeters: distToStop,
            remainingDistanceMeters: remainingMeters,
            estimatedRemainingSeconds: estSeconds,
            lastAnnouncement: ann ?? snapshot.lastAnnouncement,
          ),
          announcement: ann,
          priority: priority,
        );
      }
    }

    return SathiEngineEvent(
      snapshot: ActiveNavigationSnapshot(
        originName: snapshot.originName,
        origin: snapshot.origin,
        destinationName: snapshot.destinationName,
        destination: snapshot.destination,
        stops: snapshot.stops,
        currentStopIndex: stopIndex,
        distanceToNextStopMeters: remainingMeters,
        remainingDistanceMeters: remainingMeters,
        estimatedRemainingSeconds: estSeconds,
        lastAnnouncement: snapshot.lastAnnouncement,
      ),
    );
  }

  double _minDistanceToPolyline(LatLng point, List<LatLng> polyline) {
    var minDist = double.infinity;
    for (final vertex in polyline) {
      final d = _distance.as(LengthUnit.Meter, point, vertex);
      if (d < minDist) minDist = d;
    }
    return minDist;
  }
}
