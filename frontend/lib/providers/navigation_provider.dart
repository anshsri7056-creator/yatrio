import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../data/sources/gps_location_service.dart';
import '../features/navigation/services/demo_navigation_service.dart';
import '../models/navigation_model.dart';
import '../services/backend_navigation_service.dart';
import '../services/gps_noise_filter.dart';
import '../services/navigation_service.dart';
import '../services/sathi_navigation_engine.dart';
import '../services/sathi_voice_service.dart';

/// Coordinates active bus navigation across two non-automatic modes:
/// 1) [NavigationMode.live]: real GPS stream filtered via [GpsNoiseFilter].
/// 2) [NavigationMode.demo]: manual stepping through every stop & polyline point.
class NavigationProvider extends ChangeNotifier {
  NavigationProvider({
    SathiNavigationEngine? engine,
    NavigationService? notificationService,
    GpsNoiseFilter? noiseFilter,
    GpsLocationService? gpsService,
    BackendNavigationService? backendService,
    DemoNavigationService? demoService,
    this.voiceService,
  })  : _engine = engine ?? SathiNavigationEngine(),
        _notificationService = notificationService ?? NavigationService(),
        _noiseFilter = noiseFilter ?? GpsNoiseFilter(),
        _gpsService = gpsService ?? const GpsLocationService(),
        _backendService = backendService ?? BackendNavigationService(),
        _demoService = demoService ?? DemoNavigationService();

  final SathiNavigationEngine _engine;
  final NavigationService _notificationService;
  final GpsNoiseFilter _noiseFilter;
  final GpsLocationService _gpsService;
  final BackendNavigationService _backendService;
  final DemoNavigationService _demoService;
  SathiVoiceService? voiceService;

  static const Distance _distance = Distance();

  void attachVoiceService(SathiVoiceService service) {
    voiceService = service;
  }

  ActiveNavigationSnapshot? _snapshot;
  ActiveNavigationSnapshot? get snapshot => _snapshot;

  List<LatLng> _routePolyline = const [];
  List<LatLng> get routePolyline => _routePolyline;

  NavigationMode _mode = NavigationMode.live;
  NavigationMode get mode => _mode;

  bool get isActive => _snapshot != null && !_snapshot!.isDestinationReached;
  bool get isPaused => _snapshot?.isPaused ?? false;
  bool get isDemoPlaying => _demoService.isRunning && !_demoService.isPaused;
  double get demoProgressFraction {
    final snap = _snapshot;
    if (snap == null) return 0.0;
    if (snap.totalPolylinePoints > 1) {
      return (snap.currentPolylineIndex / (snap.totalPolylinePoints - 1))
          .clamp(0.0, 1.0);
    }
    if (snap.stops.length > 1) {
      return (snap.currentStopIndex / (snap.stops.length - 1)).clamp(0.0, 1.0);
    }
    return snap.isDestinationReached ? 1.0 : 0.0;
  }

  NavigationAnnouncement? get lastAnnouncement => _snapshot?.lastAnnouncement;
  LatLng? get activePosition => _snapshot?.currentPosition;

  VoidCallback? onRouteDeviated;
  String _languageCode = 'en';
  String? _authToken;
  String? _backendSessionId;
  StreamSubscription<({LatLng position, double accuracyMeters})>? _gpsSub;

  void setAuthToken(String? token) {
    _authToken = token;
  }

  Future<void> startNavigation({
    required String originName,
    required LatLng origin,
    required String destinationName,
    required LatLng destination,
    required List<NavigationStop> stops,
    List<LatLng> routePolyline = const [],
    double initialDistanceMeters = 0,
    double initialDurationSeconds = 0,
    String languageCode = 'en',
    NavigationMode initialMode = NavigationMode.live,
    bool autoStartGpsStream = true,
  }) async {
    _languageCode = languageCode;
    _mode = initialMode;
    _routePolyline = DemoNavigationService.resolveEffectivePolyline(
      routePolyline: routePolyline,
      stops: stops,
    );
    _demoService.stop();
    _engine.reset();
    _noiseFilter.reset();
    await _gpsSub?.cancel();
    _gpsSub = null;

    final startAnn = _engine.buildStartAnnouncement(languageCode: languageCode);
    final initialPos = _routePolyline.isNotEmpty ? _routePolyline.first : origin;

    _snapshot = ActiveNavigationSnapshot(
      originName: originName,
      origin: origin,
      destinationName: destinationName,
      destination: destination,
      stops: stops,
      currentStopIndex: 0,
      distanceToNextStopMeters: initialDistanceMeters,
      remainingDistanceMeters: initialDistanceMeters,
      estimatedRemainingSeconds: initialDurationSeconds,
      mode: initialMode,
      currentPosition: initialPos,
      currentPolylineIndex: 0,
      totalPolylinePoints: _routePolyline.length,
      lastAnnouncement: startAnn,
    );
    notifyListeners();

    if (initialMode == NavigationMode.live && autoStartGpsStream) {
      _startLiveGpsStream();
    }

    _backendSessionId = await _backendService.startSession(
      bearerToken: _authToken,
      originName: originName,
      originLat: origin.latitude,
      originLon: origin.longitude,
      destinationName: destinationName,
      destinationLat: destination.latitude,
      destinationLon: destination.longitude,
      mode: initialMode,
      stops: stops,
    );

    await voiceService?.enqueue(
      startAnn.message,
      priority: VoicePriority.normal,
      allowDuplicate: true,
    );
    _notificationService
        .showNavigationNotification(
          title: 'Yatrio • Navigating to $destinationName',
          body: stops.isNotEmpty
              ? 'Next stop: ${stops.first.name}'
              : 'Sathi voice guidance active',
        )
        .catchError((_) {});
  }

  /// Switches between [NavigationMode.live] and [NavigationMode.demo].
  Future<void> setMode(
    NavigationMode newMode, {
    bool startGpsStream = true,
  }) async {
    if (_mode == newMode) return;
    _mode = newMode;
    _demoService.stop();
    await _gpsSub?.cancel();
    _gpsSub = null;

    if (newMode == NavigationMode.live) {
      _noiseFilter.reset();
      if (startGpsStream) {
        _startLiveGpsStream();
      }
    }

    if (_snapshot != null) {
      _snapshot = _snapshot!.copyWith(
        mode: newMode,
        rejectedFixCount: _noiseFilter.rejectedCount,
      );
      notifyListeners();
    }

    await _backendService.updateSession(
      bearerToken: _authToken,
      sessionId: _backendSessionId,
      mode: newMode,
    );
  }

  void _startLiveGpsStream() {
    try {
      _gpsSub = _gpsService.watchPositionWithAccuracy().listen(
        (fix) {
          onLocationUpdate(
            fix.position,
            accuracyMeters: fix.accuracyMeters,
          );
        },
        onError: (_) {},
      );
    } catch (_) {
      // Headless / permission-denied environments won't crash.
    }
  }

  /// Processes a raw GPS fix in [NavigationMode.live] through [GpsNoiseFilter].
  Future<void> onLocationUpdate(
    LatLng userPosition, {
    double? accuracyMeters,
    DateTime? timestamp,
  }) async {
    final current = _snapshot;
    if (current == null || current.isPaused || current.isDestinationReached) {
      return;
    }

    LatLng effectivePosition = userPosition;
    double? filteredAccuracy = accuracyMeters;

    if (_mode == NavigationMode.live) {
      final filtered = _noiseFilter.process(
        userPosition,
        accuracyMeters: accuracyMeters,
        timestamp: timestamp,
        routePolyline: _routePolyline,
      );
      if (!filtered.accepted || filtered.position == null) {
        _snapshot = current.copyWith(
          rejectedFixCount: _noiseFilter.rejectedCount,
        );
        notifyListeners();
        return;
      }
      effectivePosition = filtered.position!;
      filteredAccuracy = filtered.accuracyMeters;
    }

    final event = _engine.processGpsUpdate(
      userPosition: effectivePosition,
      snapshot: current,
      routePolyline: _routePolyline,
      accuracyMeters: filteredAccuracy,
      languageCode: _languageCode,
    );

    _snapshot = event.snapshot.copyWith(
      mode: _mode,
      currentPosition: effectivePosition,
      filteredAccuracyMeters: filteredAccuracy,
      rejectedFixCount: _noiseFilter.rejectedCount,
    );
    notifyListeners();

    if (event.routeDeviated) {
      onRouteDeviated?.call();
    }

    if (event.snapshot.currentStopIndex != current.currentStopIndex) {
      _backendService.updateSession(
        bearerToken: _authToken,
        sessionId: _backendSessionId,
        currentStopIndex: event.snapshot.currentStopIndex,
        status: event.snapshot.isDestinationReached ? 'completed' : 'active',
      );
    }

    final ann = event.announcement;
    if (ann != null) {
      await voiceService?.enqueue(ann.message, priority: event.priority);
      if (event.snapshot.isDestinationReached) {
        await _notificationService.cancelNavigationNotification();
      } else {
        final next =
            event.snapshot.nextStop?.name ?? event.snapshot.destinationName;
        _notificationService
            .showNavigationNotification(
              title: 'Yatrio • Next: $next',
              body: ann.message,
            )
            .catchError((_) {});
      }
    }
  }

  /// Manual Demo Mode: jump directly to a specific stop index.
  Future<void> demoJumpToStop(int stopIndex) async {
    final current = _snapshot;
    if (current == null || current.stops.isEmpty) return;

    final clamped = stopIndex.clamp(0, current.stops.length - 1);
    final stop = current.stops[clamped];
    final polyIdx = _nearestPolylineIndex(stop.latLng);
    await _applyManualDemoPosition(
      pos: stop.latLng,
      stopIndex: clamped,
      polylineIndex: polyIdx,
    );
  }

  Future<void> demoNextStop() async {
    final current = _snapshot;
    if (current == null || current.stops.isEmpty) return;
    await demoJumpToStop(current.currentStopIndex + 1);
  }

  Future<void> demoPreviousStop() async {
    final current = _snapshot;
    if (current == null || current.stops.isEmpty) return;
    await demoJumpToStop(current.currentStopIndex - 1);
  }

  /// Manual Demo Mode: step forward/backward along route polyline points.
  Future<void> demoStepPolyline(int delta) async {
    final current = _snapshot;
    if (current == null || _routePolyline.isEmpty) return;
    await demoJumpToPolylineIndex(current.currentPolylineIndex + delta);
  }

  Future<void> demoJumpToPolylineIndex(int index) async {
    final current = _snapshot;
    if (current == null || _routePolyline.isEmpty) return;
    final clamped = index.clamp(0, _routePolyline.length - 1);
    final pos = _routePolyline[clamped];
    final nearestStopIdx = _nearestStopIndex(pos, current.stops);
    await _applyManualDemoPosition(
      pos: pos,
      stopIndex: nearestStopIdx,
      polylineIndex: clamped,
    );
  }

  Future<void> _applyManualDemoPosition({
    required LatLng pos,
    required int stopIndex,
    required int polylineIndex,
  }) async {
    final current = _snapshot;
    if (current == null) return;

    final remDist = _distance.as(LengthUnit.Meter, pos, current.destination);
    final nextStopDist = stopIndex < current.stops.length
        ? _distance.as(LengthUnit.Meter, pos, current.stops[stopIndex].latLng)
        : remDist;
    final estSeconds = (remDist / 7.5).clamp(0.0, 86400.0);
    final reachedDest = stopIndex >= current.stops.length - 1 && remDist <= 50;

    final stopName = stopIndex < current.stops.length
        ? current.stops[stopIndex].name
        : current.destinationName;

    final msg = reachedDest
        ? (_languageCode == 'hi'
            ? 'आप अपने गंतव्य $stopName पर पहुँच गए हैं।'
            : 'Arrived at destination $stopName.')
        : (_languageCode == 'hi'
            ? 'डेमो मोड: अगला स्टॉप $stopName है।'
            : 'Demo mode: Approaching $stopName.');

    final ann = NavigationAnnouncement(
      message: msg,
      type: reachedDest
          ? AnnouncementType.destinationReached
          : AnnouncementType.approachingStop,
      timestamp: DateTime.now(),
      stopName: stopName,
    );

    _snapshot = current.copyWith(
      mode: NavigationMode.demo,
      currentPosition: pos,
      currentStopIndex: stopIndex,
      currentPolylineIndex: polylineIndex,
      totalPolylinePoints: _routePolyline.length,
      distanceToNextStopMeters: nextStopDist,
      remainingDistanceMeters: remDist,
      estimatedRemainingSeconds: estSeconds,
      isDestinationReached: reachedDest,
      lastAnnouncement: ann,
    );
    notifyListeners();

    await voiceService?.enqueue(
      ann.message,
      priority: VoicePriority.normal,
      allowDuplicate: true,
    );

    await _backendService.updateSession(
      bearerToken: _authToken,
      sessionId: _backendSessionId,
      currentStopIndex: stopIndex,
      mode: NavigationMode.demo,
      status: reachedDest ? 'completed' : 'active',
    );
  }

  int _nearestPolylineIndex(LatLng target) {
    if (_routePolyline.isEmpty) return 0;
    var bestIdx = 0;
    var bestDist = double.infinity;
    for (var i = 0; i < _routePolyline.length; i++) {
      final d = _distance.as(LengthUnit.Meter, target, _routePolyline[i]);
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  int _nearestStopIndex(LatLng target, List<NavigationStop> stops) {
    if (stops.isEmpty) return 0;
    var bestIdx = 0;
    var bestDist = double.infinity;
    for (var i = 0; i < stops.length; i++) {
      final d = _distance.as(LengthUnit.Meter, target, stops[i].latLng);
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  Future<void> notifyRouteChanged(
    List<NavigationStop> updatedStops, {
    List<LatLng> routePolyline = const [],
  }) async {
    final current = _snapshot;
    if (current == null) return;
    _routePolyline = routePolyline;
    _engine.reset();
    _noiseFilter.reset();
    final ann = _engine.buildRouteChangedAnnouncement(
      languageCode: _languageCode,
    );
    _snapshot = ActiveNavigationSnapshot(
      originName: current.originName,
      origin: current.origin,
      destinationName: current.destinationName,
      destination: current.destination,
      stops: updatedStops,
      currentStopIndex: 0,
      distanceToNextStopMeters: current.distanceToNextStopMeters,
      remainingDistanceMeters: current.remainingDistanceMeters,
      estimatedRemainingSeconds: current.estimatedRemainingSeconds,
      mode: _mode,
      currentPosition: routePolyline.isNotEmpty ? routePolyline.first : current.origin,
      totalPolylinePoints: routePolyline.length,
      lastAnnouncement: ann,
    );
    notifyListeners();
    await voiceService?.enqueue(
      ann.message,
      priority: VoicePriority.high,
      allowDuplicate: true,
    );
  }

  /// Starts progressive timed simulation along the route polyline & stop sequence.
  void startDemoPlayback() {
    if (_snapshot == null || _mode != NavigationMode.demo) return;
    _demoService.start(
      onTick: () async {
        final snap = _snapshot;
        if (snap == null || _mode != NavigationMode.demo) {
          _demoService.stop();
          return;
        }
        if (_routePolyline.length > 1) {
          if (snap.currentPolylineIndex >= _routePolyline.length - 1) {
            _demoService.stop();
            notifyListeners();
            return;
          }
          await demoStepPolyline(1);
        } else if (snap.stops.length > 1) {
          if (snap.currentStopIndex >= snap.stops.length - 1) {
            _demoService.stop();
            notifyListeners();
            return;
          }
          await demoNextStop();
        } else {
          _demoService.stop();
        }
      },
    );
    notifyListeners();
  }

  void toggleDemoPlayback() {
    if (!_demoService.isRunning) {
      startDemoPlayback();
      return;
    }
    if (_demoService.isPaused) {
      _demoService.resume();
    } else {
      _demoService.pause();
    }
    notifyListeners();
  }

  Future<void> resetDemo() async {
    _demoService.stop();
    if (_snapshot == null) return;
    await demoJumpToStop(0);
  }

  void pause() {
    final current = _snapshot;
    if (current == null) return;
    _demoService.pause();
    _snapshot = current.copyWith(isPaused: true);
    voiceService?.pause();
    notifyListeners();
  }

  void resume() {
    final current = _snapshot;
    if (current == null) return;
    _demoService.resume();
    _snapshot = current.copyWith(isPaused: false);
    voiceService?.resume();
    notifyListeners();
  }

  Future<void> endNavigation() async {
    _demoService.stop();
    await _gpsSub?.cancel();
    _gpsSub = null;
    await _backendService.updateSession(
      bearerToken: _authToken,
      sessionId: _backendSessionId,
      status: 'completed',
    );
    _backendSessionId = null;
    _snapshot = null;
    _routePolyline = const [];
    _engine.reset();
    _noiseFilter.reset();
    await voiceService?.stop();
    await _notificationService.cancelNavigationNotification();
    notifyListeners();
  }

  @override
  void dispose() {
    _demoService.dispose();
    _gpsSub?.cancel();
    super.dispose();
  }
}
