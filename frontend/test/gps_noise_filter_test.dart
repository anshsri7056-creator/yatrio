import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:yatrio/services/gps_noise_filter.dart';

void main() {
  group('GpsNoiseFilter', () {
    test('rejects low-accuracy fixes above maxAccuracyMeters', () {
      final filter = GpsNoiseFilter(maxAccuracyMeters: 35.0);
      final res = filter.process(
        const LatLng(28.7179, 77.0639),
        accuracyMeters: 55.0,
      );
      expect(res.accepted, isFalse);
      expect(res.rejectionReason, 'low_accuracy');
      expect(filter.rejectedCount, 1);
    });

    test('rejects impossible speed / teleportation jumps', () {
      final filter = GpsNoiseFilter(maxSpeedMetersPerSec: 40.0);
      final t0 = DateTime(2026, 12, 25, 9, 0, 0);
      final t1 = t0.add(const Duration(seconds: 1));

      final first = filter.process(
        const LatLng(28.7179, 77.0639),
        accuracyMeters: 8.0,
        timestamp: t0,
      );
      expect(first.accepted, isTrue);

      // ~5 km jump in 1 second -> rejected
      final jump = filter.process(
        const LatLng(28.6675, 77.2282),
        accuracyMeters: 8.0,
        timestamp: t1,
      );
      expect(jump.accepted, isFalse);
      expect(jump.rejectionReason, 'speed_outlier');
      expect(filter.rejectedCount, 1);
    });

    test('smooths valid fixes and snaps to close route polyline', () {
      final filter = GpsNoiseFilter(polylineSnapThresholdMeters: 30.0);
      const polyline = [
        LatLng(28.717900, 77.063900),
        LatLng(28.717900, 77.065000),
      ];

      // Slightly off the line (~11m north)
      final res = filter.process(
        const LatLng(28.718000, 77.064400),
        accuracyMeters: 6.0,
        routePolyline: polyline,
      );
      expect(res.accepted, isTrue);
      // Snapped latitude should match the polyline latitude (~28.717900)
      expect(res.position!.latitude, closeTo(28.717900, 0.00001));
    });
  });
}
