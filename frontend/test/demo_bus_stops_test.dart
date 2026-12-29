import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide NavigationMode;
import 'package:provider/provider.dart';
import 'package:yatrio/features/navigation/services/demo_navigation_service.dart';
import 'package:yatrio/features/navigation/widgets/bus_stop_marker.dart';
import 'package:yatrio/features/navigation/widgets/demo_bus_marker.dart';
import 'package:yatrio/features/navigation/widgets/stop_information_sheet.dart';
import 'package:yatrio/models/navigation_model.dart';
import 'package:yatrio/providers/navigation_provider.dart';
import 'package:yatrio/providers/voice_assistant_provider.dart';
import 'package:yatrio/screens/navigation/active_navigation_screen.dart';
import 'package:yatrio/state/location_provider.dart';
import 'package:yatrio/state/map_provider.dart';
import 'package:yatrio/state/route_provider.dart';

void main() {
  const stops = [
    NavigationStop(
      name: 'Kashmere Gate ISBT',
      latitude: 28.6675,
      longitude: 77.2282,
      order: 1,
    ),
    NavigationStop(
      name: 'Mori Gate',
      latitude: 28.6660,
      longitude: 77.2255,
      order: 2,
    ),
    NavigationStop(
      name: 'Tis Hazari',
      latitude: 28.6650,
      longitude: 77.2225,
      order: 3,
    ),
  ];

  group('DemoNavigationService & NavigationProvider demo playback', () {
    test('resolveEffectivePolyline falls back to stops when shape is empty', () {
      final resolved = DemoNavigationService.resolveEffectivePolyline(
        routePolyline: const [],
        stops: stops,
      );
      expect(resolved, hasLength(3));
      expect(resolved.first, stops.first.latLng);
      expect(resolved.last, stops.last.latLng);
    });

    test('timed demo playback advances, pauses, resets, and disposes cleanly',
        () async {
      final nav = NavigationProvider(
        demoService: DemoNavigationService(
          tickInterval: const Duration(milliseconds: 40),
        ),
      );
      await nav.startNavigation(
        originName: 'Kashmere Gate ISBT',
        origin: stops.first.latLng,
        destinationName: 'Tis Hazari',
        destination: stops.last.latLng,
        stops: stops,
        routePolyline: [
          stops[0].latLng,
          stops[1].latLng,
          stops[2].latLng,
          stops[2].latLng,
        ],
        initialMode: NavigationMode.demo,
        autoStartGpsStream: false,
      );

      expect(nav.demoProgressFraction, 0.0);
      nav.startDemoPlayback();
      expect(nav.isDemoPlaying, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 55));
      expect(nav.snapshot!.currentPolylineIndex, greaterThan(0));
      expect(nav.demoProgressFraction, greaterThan(0.0));

      nav.toggleDemoPlayback();
      expect(nav.isDemoPlaying, isFalse);

      await nav.resetDemo();
      expect(nav.snapshot!.currentStopIndex, 0);
      expect(nav.snapshot!.currentPolylineIndex, 0);

      nav.dispose();
    });

    testWidgets(
        'ActiveNavigationScreen renders demo bus stops, demo marker, and stop sheet',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final nav = NavigationProvider();
      await nav.startNavigation(
        originName: 'Kashmere Gate ISBT',
        origin: stops.first.latLng,
        destinationName: 'Tis Hazari',
        destination: stops.last.latLng,
        stops: stops,
        initialMode: NavigationMode.demo,
        autoStartGpsStream: false,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => LocationProvider()),
            ChangeNotifierProvider(create: (_) => MapProvider()),
            ChangeNotifierProvider(create: (_) => RouteProvider()),
            ChangeNotifierProvider.value(value: nav),
            ChangeNotifierProvider(create: (_) => VoiceAssistantProvider()),
          ],
          child: const MaterialApp(
            home: ActiveNavigationScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(BusStopMarker), findsNWidgets(3));
      expect(find.byType(DemoBusMarker), findsOneWidget);
      expect(find.text('DEMO MODE • Simulated Bus'), findsOneWidget);
      expect(find.byKey(const Key('demo_play_pause_btn')), findsOneWidget);
      expect(find.byKey(const Key('demo_reset_btn')), findsOneWidget);

      await tester.tap(find.byType(BusStopMarker).at(1));
      await tester.pumpAndSettle();

      expect(find.byType(StopInformationSheet), findsOneWidget);
      expect(find.text('Stop 2 of 3'), findsOneWidget);
      expect(find.text('Next Upcoming Stop'), findsOneWidget);
    });
  });
}
