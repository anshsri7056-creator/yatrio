import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:latlong2/latlong.dart';

import '../models/navigation_model.dart';

/// GPS-driven navigation engine that tracks upcoming route stops, prevents duplicate
/// announcements, detects passed stops/destination arrival, and posts Android notifications.
class NavigationService {
  NavigationService({
    this.thresholds = const NavigationThresholds(),
    FlutterLocalNotificationsPlugin? notifications,
  }) : _notifications = notifications ?? FlutterLocalNotificationsPlugin();

  final NavigationThresholds thresholds;
  final FlutterLocalNotificationsPlugin _notifications;
  static const Distance _distance = Distance();
  static const String _channelId = 'yatrio_active_navigation';
  static const int _notificationId = 9001;

  bool _notificationsInitialized = false;
  final Set<String> _announcedKeys = <String>{};
  double? _closestDistanceToCurrentStop;

  Future<void> initNotifications() async {
    if (_notificationsInitialized) return;
    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const settings = InitializationSettings(android: androidSettings);
      await _notifications.initialize(settings);
      final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
      _notificationsInitialized = true;
    } on MissingPluginException {
      // Ignore in headless widget/unit tests.
    } catch (_) {}
  }

  void resetSession() {
    _announcedKeys.clear();
    _closestDistanceToCurrentStop = null;
  }

  NavigationAnnouncement buildStartAnnouncement({String languageCode = 'en'}) {
    final msg = languageCode == 'hi'
        ? 'नमस्ते! मैं साथी हूँ। आपकी यात्रा शुरू हो गई है। मैं पूरे सफर में आपका मार्गदर्शन करूँगा।'
        : 'Hello! I am Sathi. Your journey has started. I will guide you throughout your trip.';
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

  /// Evaluates [userPosition] against [snapshot] and returns an updated snapshot
  /// plus an optional [NavigationAnnouncement] if a distance threshold was crossed.
  ({ActiveNavigationSnapshot snapshot, NavigationAnnouncement? announcement})
      evaluatePosition({
    required LatLng userPosition,
    required ActiveNavigationSnapshot snapshot,
    String languageCode = 'en',
  }) {
    if (snapshot.isPaused || snapshot.isDestinationReached) {
      return (snapshot: snapshot, announcement: null);
    }

    final remainingMeters =
        _distance.as(LengthUnit.Meter, userPosition, snapshot.destination);
    final estSeconds = (remainingMeters / 7.5).clamp(0.0, 86400.0);

    // 1. Check destination arrival
    if (remainingMeters <= thresholds.destinationReachedMeters &&
        _announcedKeys.add('dest_reached')) {
      final msg = languageCode == 'hi'
          ? 'आप अपने गंतव्य पर सफलतापूर्वक पहुँच गए हैं। यात्रियो के साथ यात्रा करने के लिए धन्यवाद।'
          : 'You have successfully reached your destination. Thank you for travelling with Yatrio.';
      final ann = NavigationAnnouncement(
        message: msg,
        type: AnnouncementType.destinationReached,
        timestamp: DateTime.now(),
        stopName: snapshot.destinationName,
      );
      return (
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
      );
    }

    // 2. Check approaching destination
    if (remainingMeters <= thresholds.destinationApproachingMeters &&
        _announcedKeys.add('dest_approaching')) {
      final msg = languageCode == 'hi'
          ? 'आप अपने गंतव्य के करीब पहुँच रहे हैं। कृपया बस से उतरने की तैयारी करें।'
          : 'You are approaching your destination. Please prepare to get off the bus.';
      final ann = NavigationAnnouncement(
        message: msg,
        type: AnnouncementType.approachingDestination,
        timestamp: DateTime.now(),
        stopName: snapshot.destinationName,
      );
      return (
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
      );
    }

    // 3. Evaluate upcoming ordered stop
    var stopIndex = snapshot.currentStopIndex;
    if (stopIndex < snapshot.stops.length) {
      final currentStop = snapshot.stops[stopIndex];
      var distToStop = _distance.as(LengthUnit.Meter, userPosition, currentStop.latLng);

      // Detect passed stop: came close (< passedStopResetMeters) and now moving away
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
        final targetStop = snapshot.stops[stopIndex];
        NavigationAnnouncement? ann;

        if (distToStop <= thresholds.immediateStopMeters &&
            _announcedKeys.add('stop_${stopIndex}_50')) {
          ann = _buildStopAnnouncement(
            targetStop.name,
            AnnouncementType.immediateStop,
            languageCode,
          );
        } else if (distToStop <= thresholds.approachingStopMeters &&
            _announcedKeys.add('stop_${stopIndex}_200')) {
          ann = _buildStopAnnouncement(
            targetStop.name,
            AnnouncementType.approachingStop,
            languageCode,
          );
        } else if (distToStop <= thresholds.earlyStopMeters &&
            _announcedKeys.add('stop_${stopIndex}_500')) {
          ann = _buildStopAnnouncement(
            targetStop.name,
            AnnouncementType.earlyStop,
            languageCode,
          );
        }

        return (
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
        );
      }
    }

    return (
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
      announcement: null,
    );
  }

  NavigationAnnouncement _buildStopAnnouncement(
    String stopName,
    AnnouncementType type,
    String languageCode,
  ) {
    final String msg;
    if (languageCode == 'hi') {
      msg = switch (type) {
        AnnouncementType.immediateStop =>
          'आप $stopName स्टॉप पर पहुँच रहे हैं। कृपया उतरने के लिए तैयार रहें।',
        AnnouncementType.approachingStop =>
          'आपका अगला बस स्टॉप $stopName है। कृपया तैयार हो जाएँ।',
        _ => 'आगे आने वाला स्टॉप $stopName है।',
      };
    } else {
      msg = switch (type) {
        AnnouncementType.immediateStop =>
          'Arriving at $stopName. Please get ready to exit.',
        AnnouncementType.approachingStop =>
          'Your next bus stop is $stopName. Please get ready.',
        _ => 'Upcoming bus stop: $stopName in 500 metres.',
      };
    }
    return NavigationAnnouncement(
      message: msg,
      type: type,
      timestamp: DateTime.now(),
      stopName: stopName,
    );
  }

  Future<void> showNavigationNotification({
    required String title,
    required String body,
  }) async {
    await initNotifications();
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Active Bus Navigation',
          channelDescription: 'Live Sathi navigation & upcoming stop alerts',
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
        ),
      );
      await _notifications.show(_notificationId, title, body, details);
    } on MissingPluginException {
      // Ignore in tests.
    } catch (_) {}
  }

  Future<void> cancelNavigationNotification() async {
    try {
      await _notifications.cancel(_notificationId);
    } catch (_) {}
  }
}
