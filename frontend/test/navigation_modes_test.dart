import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:yatrio/models/navigation_model.dart';
import 'package:yatrio/providers/navigation_provider.dart';

void main() {
  group('NavigationProvider Live & Demo Modes', () {
    const stops = [
      NavigationStop(
        name: 'Rohini Sec 22 Terminal',
        latitude: 28.717971,
        longitude: 77.063900,
        order: 0,
      ),
      NavigationStop(
        name: 'Lakhhi Ram Park',
        latitude: 28.713533,
        longitude: 77.060302,
        order: 1,
      ),
      NavigationStop(
        name: 'Aman Vihar',
        latitude: 28.711313,
        longitude: 77.063228,
        order: 2,
      ),
    ];

    const polyline = [
      LatLng(28.717971, 77.063900),
      LatLng(28.715500, 77.062000),
      LatLng(28.713533, 77.060302),
      LatLng(28.712400, 77.061800),
      LatLng(28.711313, 77.063228),
    ];

    test('Live GPS mode filters noisy fixes and updates filtered accuracy', () async {
      final nav = NavigationProvider();
      await nav.startNavigation(
        originName: 'Rohini Sec 22 Terminal',
        origin: stops.first.latLng,
        destinationName: 'Aman Vihar',
        destination: stops.last.latLng,
        stops: stops,
        routePolyline: polyline,
        initialMode: NavigationMode.live,
        autoStartGpsStream: false,
      );

      // Noisy fix (>35m) should be rejected
      await nav.onLocationUpdate(
        const LatLng(28.717971, 77.063900),
        accuracyMeters: 60.0,
      );
      expect(nav.snapshot!.rejectedFixCount, 1);

      // Accurate fix should be accepted
      await nav.onLocationUpdate(
        const LatLng(28.713533, 77.060302),
        accuracyMeters: 7.0,
      );
      expect(nav.snapshot!.filteredAccuracyMeters, 7.0);
      expect(nav.snapshot!.rejectedFixCount, 1);
    });

    test('Demo mode is manual-only and steps through stops and polyline points', () async {
      final nav = NavigationProvider();
      await nav.startNavigation(
        originName: 'Rohini Sec 22 Terminal',
        origin: stops.first.latLng,
        destinationName: 'Aman Vihar',
        destination: stops.last.latLng,
        stops: stops,
        routePolyline: polyline,
        initialMode: NavigationMode.demo,
        autoStartGpsStream: false,
      );

      expect(nav.mode, NavigationMode.demo);
      expect(nav.snapshot!.currentStopIndex, 0);

      // Step forward manually along polyline points
      await nav.demoStepPolyline(1);
      expect(nav.snapshot!.currentPolylineIndex, 1);
      expect(nav.snapshot!.currentPosition, polyline[1]);

      // Jump manually back to stop 0, then step to stop 1 via demoNextStop
      await nav.demoJumpToStop(0);
      expect(nav.snapshot!.currentStopIndex, 0);
      await nav.demoNextStop();
      expect(nav.snapshot!.currentStopIndex, 1);
      expect(nav.snapshot!.currentPosition, stops[1].latLng);

      // Jump manually to final stop
      await nav.demoJumpToStop(2);
      expect(nav.snapshot!.currentStopIndex, 2);
      expect(nav.snapshot!.isDestinationReached, isTrue);

      // Step back manually to stop 1
      await nav.demoPreviousStop();
      expect(nav.snapshot!.currentStopIndex, 1);
      expect(nav.snapshot!.isDestinationReached, isFalse);
    });
  });
}
