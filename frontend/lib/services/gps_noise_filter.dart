import 'package:latlong2/latlong.dart';

class FilteredGpsResult {
  const FilteredGpsResult({
    required this.accepted,
    this.position,
    this.accuracyMeters,
    this.rejectionReason,
  });

  final bool accepted;
  final LatLng? position;
  final double? accuracyMeters;
  final String? rejectionReason;
}

/// Filters noisy GPS fixes using accuracy gating, speed/jump outlier rejection,
/// accuracy-weighted EMA smoothing, and optional route-polyline snapping.
class GpsNoiseFilter {
  GpsNoiseFilter({
    this.maxAccuracyMeters = 35.0,
    this.maxSpeedMetersPerSec = 40.0,
    this.polylineSnapThresholdMeters = 30.0,
  });

  final double maxAccuracyMeters;
  final double maxSpeedMetersPerSec;
  final double polylineSnapThresholdMeters;

  static const Distance _distance = Distance();

  LatLng? _lastSmoothed;
  DateTime? _lastTimestamp;
  int _rejectedCount = 0;

  int get rejectedCount => _rejectedCount;
  LatLng? get lastPosition => _lastSmoothed;

  void reset() {
    _lastSmoothed = null;
    _lastTimestamp = null;
    _rejectedCount = 0;
  }

  FilteredGpsResult process(
    LatLng rawPosition, {
    double? accuracyMeters,
    DateTime? timestamp,
    List<LatLng> routePolyline = const [],
  }) {
    final now = timestamp ?? DateTime.now();

    // 1. Accuracy gate
    if (accuracyMeters != null && accuracyMeters > maxAccuracyMeters) {
      _rejectedCount++;
      return FilteredGpsResult(
        accepted: false,
        accuracyMeters: accuracyMeters,
        rejectionReason: 'low_accuracy',
      );
    }

    // 2. Speed / teleportation outlier rejection
    if (_lastSmoothed != null && _lastTimestamp != null) {
      final elapsedMs = now.difference(_lastTimestamp!).inMilliseconds;
      if (elapsedMs > 0) {
        final distMeters = _distance.as(LengthUnit.Meter, _lastSmoothed!, rawPosition);
        final speedMps = distMeters / (elapsedMs / 1000.0);
        if (speedMps > maxSpeedMetersPerSec && distMeters > 50.0) {
          _rejectedCount++;
          return FilteredGpsResult(
            accepted: false,
            accuracyMeters: accuracyMeters,
            rejectionReason: 'speed_outlier',
          );
        }
      }
    }

    // 3. Accuracy-weighted Exponential Moving Average (EMA) smoothing
    LatLng smoothed;
    if (_lastSmoothed == null) {
      smoothed = rawPosition;
    } else {
      final acc = (accuracyMeters ?? 12.0).clamp(3.0, maxAccuracyMeters);
      // Higher accuracy (smaller acc) gives higher weight to the new measurement.
      final alpha = (1.0 - (acc / (maxAccuracyMeters * 1.3))).clamp(0.25, 0.78);
      smoothed = LatLng(
        _lastSmoothed!.latitude + alpha * (rawPosition.latitude - _lastSmoothed!.latitude),
        _lastSmoothed!.longitude + alpha * (rawPosition.longitude - _lastSmoothed!.longitude),
      );
    }

    // 4. Optional snapping to active OSM/GTFS route polyline
    if (routePolyline.length >= 2) {
      smoothed = _snapToPolylineIfClose(smoothed, routePolyline);
    }

    _lastSmoothed = smoothed;
    _lastTimestamp = now;

    return FilteredGpsResult(
      accepted: true,
      position: smoothed,
      accuracyMeters: accuracyMeters,
    );
  }

  LatLng _snapToPolylineIfClose(LatLng pt, List<LatLng> polyline) {
    LatLng? bestProj;
    var bestDist = double.infinity;

    for (var i = 0; i < polyline.length - 1; i++) {
      final proj = _projectPointOnSegment(pt, polyline[i], polyline[i + 1]);
      final d = _distance.as(LengthUnit.Meter, pt, proj);
      if (d < bestDist) {
        bestDist = d;
        bestProj = proj;
      }
    }

    if (bestProj != null && bestDist <= polylineSnapThresholdMeters) {
      return bestProj;
    }
    return pt;
  }

  LatLng _projectPointOnSegment(LatLng p, LatLng a, LatLng b) {
    final dx = b.longitude - a.longitude;
    final dy = b.latitude - a.latitude;
    final lenSq = dx * dx + dy * dy;
    if (lenSq == 0) return a;
    final t = (((p.longitude - a.longitude) * dx + (p.latitude - a.latitude) * dy) / lenSq)
        .clamp(0.0, 1.0);
    return LatLng(a.latitude + t * dy, a.longitude + t * dx);
  }
}
