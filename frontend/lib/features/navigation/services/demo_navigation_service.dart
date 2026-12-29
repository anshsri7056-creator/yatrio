import 'dart:async';

import 'package:latlong2/latlong.dart';

import '../../../models/navigation_model.dart';

/// Timed simulation driver for Demo Navigation mode.
/// Advances a simulated bus progressively along a trip's polyline (or stop
/// sequence when shape geometry is unavailable) and cleanly disposes timers.
class DemoNavigationService {
  DemoNavigationService({
    this.tickInterval = const Duration(milliseconds: 650),
  });

  final Duration tickInterval;

  Timer? _timer;
  bool _isPaused = false;
  bool _isRunning = false;

  bool get isRunning => _isRunning;
  bool get isPaused => _isPaused;

  /// Builds the effective polyline for simulation, falling back to stop
  /// coordinates when a trip has no GTFS shape geometry.
  static List<LatLng> resolveEffectivePolyline({
    required List<LatLng> routePolyline,
    required List<NavigationStop> stops,
  }) {
    if (routePolyline.length >= 2) return routePolyline;
    if (stops.length >= 2) {
      return stops.map((s) => s.latLng).toList(growable: false);
    }
    return routePolyline;
  }

  void start({required Future<void> Function() onTick}) {
    stop();
    _isRunning = true;
    _isPaused = false;
    _timer = Timer.periodic(tickInterval, (_) {
      if (_isPaused || !_isRunning) return;
      onTick();
    });
  }

  void pause() {
    _isPaused = true;
  }

  void resume() {
    _isPaused = false;
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    _isPaused = false;
  }

  void dispose() {
    stop();
  }
}
