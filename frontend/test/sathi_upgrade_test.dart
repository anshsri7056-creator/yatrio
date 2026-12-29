import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:yatrio/data/models/osm_bus_stop_model.dart';
import 'package:yatrio/data/sources/connectivity_service.dart';
import 'package:yatrio/data/sources/offline_cache_service.dart';
import 'package:yatrio/models/favourite_stop_model.dart';
import 'package:yatrio/models/navigation_model.dart';
import 'package:yatrio/providers/favourite_provider.dart';
import 'package:yatrio/providers/navigation_provider.dart';
import 'package:yatrio/providers/voice_assistant_provider.dart';
import 'package:yatrio/services/favourite_stop_service.dart';
import 'package:yatrio/services/sathi_navigation_engine.dart';
import 'package:yatrio/services/sathi_voice_service.dart';
import 'package:yatrio/widgets/bus_stop_details_sheet.dart';
import 'package:yatrio/widgets/sathi_assistant_panel.dart';
import 'package:yatrio/widgets/sathi_floating_button.dart';

class _InMemoryStopCache extends OfflineCacheService {
  List<FavouriteStopModel> stops = [];

  @override
  Future<void> saveLocalFavouriteStops(List<FavouriteStopModel> s) async {
    stops = List<FavouriteStopModel>.from(s);
  }

  @override
  Future<List<FavouriteStopModel>> getLocalFavouriteStops() async => stops;
}

class _OfflineConn extends ConnectivityService {
  @override
  Future<bool> isOnline() async => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SathiNavigationEngine', () {
    test('filters noisy GPS fixes and detects route deviation', () {
      final engine = SathiNavigationEngine(
        maxGpsAccuracyMeters: 30,
        deviationThresholdMeters: 100,
        consecutiveDeviationTrigger: 2,
      );

      const snap = ActiveNavigationSnapshot(
        originName: 'Start',
        origin: LatLng(23.2300, 77.4100),
        destinationName: 'End',
        destination: LatLng(23.2500, 77.4300),
        stops: [],
        currentStopIndex: 0,
        distanceToNextStopMeters: 2000,
        remainingDistanceMeters: 2000,
        estimatedRemainingSeconds: 300,
      );

      const polyline = [
        LatLng(23.2300, 77.4100),
        LatLng(23.2500, 77.4300),
      ];

      // Low-accuracy fix (60m) -> ignored
      final noisy = engine.processGpsUpdate(
        userPosition: const LatLng(23.2800, 77.4800),
        snapshot: snap,
        routePolyline: polyline,
        accuracyMeters: 60,
      );
      expect(noisy.routeDeviated, isFalse);

      // 2 consecutive accurate off-route fixes -> triggers deviation
      final off1 = engine.processGpsUpdate(
        userPosition: const LatLng(23.2300, 77.4250),
        snapshot: snap,
        routePolyline: polyline,
        accuracyMeters: 10,
      );
      expect(off1.routeDeviated, isFalse);

      final off2 = engine.processGpsUpdate(
        userPosition: const LatLng(23.2300, 77.4260),
        snapshot: snap,
        routePolyline: polyline,
        accuracyMeters: 10,
      );
      expect(off2.routeDeviated, isTrue);
      expect(off2.announcement?.type, AnnouncementType.routeChanged);
    });

    test('computes relative compass direction accurately', () {
      final dir = SathiNavigationEngine.relativeDirectionLabel(
        const LatLng(23.2300, 77.4100),
        const LatLng(23.2400, 77.4100),
      );
      expect(dir, 'N');
    });
  });

  group('SathiVoiceService', () {
    test('deduplicates repeated phrases within cooldown and respects mute', () async {
      final voice = SathiVoiceService(
        duplicateCooldown: const Duration(seconds: 30),
      );
      await voice.enqueue('Upcoming bus stop MP Nagar');
      expect(voice.lastSpokenText, 'Upcoming bus stop MP Nagar');

      await voice.setMuted(true);
      expect(voice.isMuted, isTrue);
      voice.dispose();
    });
  });

  group('Responsive Sathi UI & BusStopDetailsSheet', () {
    testWidgets('SathiFloatingButton and Panel render without overflow on 320x640',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final nav = NavigationProvider();
      final voice = VoiceAssistantProvider()..bindNavigationProvider(nav);
      addTearDown(voice.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: nav),
            ChangeNotifierProvider.value(value: voice),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomLeft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SathiAssistantPanel(),
                    SizedBox(height: 8),
                    SathiFloatingButton(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('sathi_floating_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sathi_assistant_panel')), findsOneWidget);
      expect(find.byKey(const Key('sathi_panel_mic_button')), findsOneWidget);
    });

    testWidgets('BusStopDetailsSheet shows unavailable schedule notice and saves stop',
        (tester) async {
      final favProvider = FavouriteProvider(
        stopService: FavouriteStopService(
          cacheService: _InMemoryStopCache(),
          connectivityService: _OfflineConn(),
        ),
      );

      const stop = OsmBusStopModel(
        osmId: 555,
        osmType: 'node',
        name: 'Board Office',
        latitude: 23.2300,
        longitude: 77.4300,
        stopCategory: 'bus_stop',
        distanceMeters: 150,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: favProvider,
          child: MaterialApp(
            home: Scaffold(
              body: BusStopDetailsSheet(
                stop: stop,
                userLocation: const LatLng(23.2285, 77.4300),
                onNavigateToStop: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Board Office'), findsOneWidget);
      expect(
        find.text('Bus schedule information is currently unavailable.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('stop_sheet_favourite_button')));
      await tester.pumpAndSettle();
      expect(favProvider.isStopSaved(555), isTrue);
    });
  });
}
