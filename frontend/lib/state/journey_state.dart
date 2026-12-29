import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models/bus_route.dart';
import '../data/models/journey.dart';

/// Manages the simulated active bus journey, timer progression, and trip history.
class JourneyState extends ChangeNotifier {
  JourneyState({
    this.tickInterval = const Duration(milliseconds: 900),
    this.autoStartTicker = true,
  });

  final Duration tickInterval;
  final bool autoStartTicker;

  Timer? _simulationTimer;

  Journey? _activeJourney;
  Journey? get activeJourney => _activeJourney;

  bool get hasActiveJourney => _activeJourney != null;

  final List<Journey> _completedJourneys = [];
  List<Journey> get completedJourneys => List.unmodifiable(_completedJourneys);

  double _progress = 0.25;
  double get progress => _progress;

  bool _isPaused = false;
  bool get isPaused => _isPaused;

  bool _isAlertMuted = false;
  bool get isAlertMuted => _isAlertMuted;

  int _lastAlertStopIndex = -1;
  bool _pendingAutoAlert = false;
  bool get pendingAutoAlert => _pendingAutoAlert;

  int get currentStopIndex {
    final route = _activeJourney?.route;
    if (route == null || route.keyStopNames.length <= 1) return 0;
    final maxIdx = route.keyStopNames.length - 1;
    final idx = (_progress * maxIdx).floor() + 1;
    return idx.clamp(1, maxIdx);
  }

  String get nextStopName {
    final route = _activeJourney?.route;
    if (route == null) return 'Upcoming Stop';
    return route.keyStopNames[currentStopIndex];
  }

  int get stopsLeft {
    final route = _activeJourney?.route;
    if (route == null) return 5;
    final total = route.stopCount;
    final remaining = ((1.0 - _progress) * total).ceil();
    return remaining.clamp(1, total);
  }

  int get etaMinutes {
    final route = _activeJourney?.route;
    if (route == null) return 12;
    final eta = ((1.0 - _progress) * route.durationMinutes).ceil();
    return eta.clamp(1, route.durationMinutes);
  }

  int get nextStopDistanceMeters {
    final route = _activeJourney?.route;
    if (route == null) return 1100;
    final segmentCount = (route.keyStopNames.length - 1).clamp(1, 10);
    final segmentProgress = (_progress * segmentCount) % 1.0;
    final remainingFraction = 1.0 - segmentProgress;
    return (remainingFraction * 1400).round().clamp(150, 1400);
  }

  /// Starts a new simulated journey on [route] and begins timer progression.
  void startNavigation(BusRoute route) {
    _simulationTimer?.cancel();
    _activeJourney = Journey(
      id: 'journey_${DateTime.now().millisecondsSinceEpoch}',
      route: route,
      startedAt: DateTime.now(),
      status: JourneyStatus.active,
    );
    _progress = 0.22;
    _isPaused = false;
    _isAlertMuted = false;
    _lastAlertStopIndex = -1;
    _pendingAutoAlert = false;

    if (autoStartTicker) {
      _startTicker();
    }
    notifyListeners();
  }

  void _startTicker() {
    _simulationTimer?.cancel();
    _simulationTimer = Timer.periodic(tickInterval, (_) {
      advanceSimulation();
    });
  }

  /// Advances the simulated bus along its polyline; also exposed for deterministic tests.
  void advanceSimulation({double step = 0.05}) {
    if (_activeJourney == null || _isPaused) return;
    _progress = (_progress + step).clamp(0.0, 0.96);

    final stopIdx = currentStopIndex;
    if (nextStopDistanceMeters <= 350 &&
        stopIdx != _lastAlertStopIndex &&
        !_isAlertMuted) {
      _lastAlertStopIndex = stopIdx;
      _pendingAutoAlert = true;
    }
    notifyListeners();
  }

  void togglePause() {
    if (_activeJourney == null) return;
    _isPaused = !_isPaused;
    notifyListeners();
  }

  void refreshEta() {
    if (_activeJourney == null) return;
    advanceSimulation(step: 0.06);
  }

  void consumePendingAlert() {
    if (!_pendingAutoAlert) return;
    _pendingAutoAlert = false;
    notifyListeners();
  }

  void acknowledgeAlert() {
    _lastAlertStopIndex = currentStopIndex;
    _pendingAutoAlert = false;
    notifyListeners();
  }

  void toggleMuteAlert() {
    _isAlertMuted = !_isAlertMuted;
    notifyListeners();
  }

  /// Stops simulation, records the trip in history, and clears active journey.
  Journey? endRide() {
    _simulationTimer?.cancel();
    _simulationTimer = null;
    final active = _activeJourney;
    if (active == null) return null;

    final completed = active.copyWith(
      completedAt: DateTime.now(),
      status: JourneyStatus.completed,
    );
    _completedJourneys.insert(0, completed);
    _activeJourney = null;
    _isPaused = false;
    _pendingAutoAlert = false;
    notifyListeners();
    return completed;
  }

  @override
  void dispose() {
    _simulationTimer?.cancel();
    super.dispose();
  }
}
