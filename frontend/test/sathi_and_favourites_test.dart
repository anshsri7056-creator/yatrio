import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:yatrio/data/sources/connectivity_service.dart';
import 'package:yatrio/data/sources/offline_cache_service.dart';
import 'package:yatrio/models/favourite_route_model.dart';
import 'package:yatrio/models/navigation_model.dart';
import 'package:yatrio/providers/favourite_provider.dart';
import 'package:yatrio/providers/navigation_provider.dart';
import 'package:yatrio/providers/voice_assistant_provider.dart';
import 'package:yatrio/services/favourite_service.dart';
import 'package:yatrio/services/navigation_service.dart';
import 'package:yatrio/services/sathi_voice_service.dart';

class _InMemoryFavCache extends OfflineCacheService {
  List<FavouriteRouteModel> stored = [];

  @override
  Future<void> saveLocalFavouriteRoutes(List<FavouriteRouteModel> routes) async {
    stored = List<FavouriteRouteModel>.from(routes);
  }

  @override
  Future<List<FavouriteRouteModel>> getLocalFavouriteRoutes() async => stored;
}

class _OfflineConnectivity extends ConnectivityService {
  @override
  Future<bool> isOnline() async => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NavigationService (Sathi GPS Thresholds)', () {
    test('triggers 500m, 200m, 50m without duplicates and detects arrival', () {
      final service = NavigationService();
      final startAnn = service.buildStartAnnouncement();
      expect(startAnn.type, AnnouncementType.started);

      const stop1 = NavigationStop(
        name: 'MP Nagar',
        latitude: 23.2332,
        longitude: 77.4343,
        order: 1,
      );
      const dest = LatLng(23.2450, 77.4500);

      var snap = ActiveNavigationSnapshot(
        originName: 'Origin',
        origin: const LatLng(23.2280, 77.4300),
        destinationName: 'SIRT College',
        destination: dest,
        stops: const [stop1],
        currentStopIndex: 0,
        distanceToNextStopMeters: 600,
        remainingDistanceMeters: 2500,
        estimatedRemainingSeconds: 300,
      );

      // ~420m from MP Nagar -> early 500m announcement
      var res = service.evaluatePosition(
        userPosition: const LatLng(23.2295, 77.4343),
        snapshot: snap,
      );
      snap = res.snapshot;
      expect(res.announcement?.type, AnnouncementType.earlyStop);
      expect(res.announcement?.message, contains('MP Nagar'));

      // Duplicate check at ~400m -> no repeat
      res = service.evaluatePosition(
        userPosition: const LatLng(23.2297, 77.4343),
        snapshot: snap,
      );
      snap = res.snapshot;
      expect(res.announcement, isNull);

      // ~150m from MP Nagar -> approaching 200m announcement
      res = service.evaluatePosition(
        userPosition: const LatLng(23.2319, 77.4343),
        snapshot: snap,
      );
      snap = res.snapshot;
      expect(res.announcement?.type, AnnouncementType.approachingStop);

      // ~30m from MP Nagar -> immediate 50m announcement
      res = service.evaluatePosition(
        userPosition: const LatLng(23.2330, 77.4343),
        snapshot: snap,
      );
      snap = res.snapshot;
      expect(res.announcement?.type, AnnouncementType.immediateStop);

      // Destination reached (<40m)
      res = service.evaluatePosition(
        userPosition: const LatLng(23.2450, 77.4501),
        snapshot: snap,
      );
      expect(res.snapshot.isDestinationReached, isTrue);
      expect(res.announcement?.type, AnnouncementType.destinationReached);
    });

    test('buildRouteChangedAnnouncement returns routeChanged type', () {
      final service = NavigationService();
      final ann = service.buildRouteChangedAnnouncement();
      expect(ann.type, AnnouncementType.routeChanged);
    });
  });

  group('VoiceAssistantProvider (Commands & Mute)', () {
    test('handles all supported Sathi voice commands and mute/unmute', () async {
      final nav = NavigationProvider();
      await nav.startNavigation(
        originName: 'MP Nagar',
        origin: const LatLng(23.2332, 77.4343),
        destinationName: 'SIRT College',
        destination: const LatLng(23.2712, 77.4981),
        stops: const [
          NavigationStop(
            name: 'Chetak Bridge',
            latitude: 23.2400,
            longitude: 77.4450,
            order: 1,
          ),
        ],
        initialDistanceMeters: 8400,
        initialDurationSeconds: 1080,
      );

      var favsOpened = false;
      var routeSaved = false;
      final voice = VoiceAssistantProvider(
        voiceService: SathiVoiceService(),
      )
        ..bindNavigationProvider(nav)
        ..currentLocationTextProvider = (() => 'You are near MP Nagar.')
        ..onShowFavouritesRequested = (() => favsOpened = true)
        ..onSaveCurrentRouteRequested = (() async {
          routeSaved = true;
          return true;
        });

      await voice.handleVoiceCommand('Hey Sathi, where am I?');
      expect(voice.lastResponse, contains('MP Nagar'));

      await voice.handleVoiceCommand('Sathi, what is my next bus stop?');
      expect(voice.lastResponse, contains('Chetak Bridge'));

      await voice.handleVoiceCommand('Sathi, how far is my destination?');
      expect(voice.lastResponse, contains('SIRT College'));

      await voice.handleVoiceCommand('Sathi, repeat the instructions.');
      expect(voice.lastResponse, contains('SIRT College'));

      await voice.handleVoiceCommand('Sathi, save this route.');
      expect(routeSaved, isTrue);

      await voice.handleVoiceCommand('Sathi, show my favourite routes.');
      expect(favsOpened, isTrue);

      await voice.handleVoiceCommand('Sathi, stop speaking.');
      expect(voice.lastResponse, 'Speech stopped.');

      await voice.toggleMute();
      expect(voice.isMuted, isTrue);
      await voice.toggleMute();
      expect(voice.isMuted, isFalse);

      voice.dispose();
    });
  });

  group('FavouriteProvider (CRUD, Duplicate Prevention, Search)', () {
    test('adds, prevents duplicates, edits, searches, and deletes routes', () async {
      final cache = _InMemoryFavCache();
      final service = FavouriteService(
        cacheService: cache,
        connectivityService: _OfflineConnectivity(),
      );
      final provider = FavouriteProvider(service: service);

      const draft = FavouriteRouteModel(
        id: '',
        routeName: 'Home to College',
        originName: 'MP Nagar',
        originLatitude: 23.2332,
        originLongitude: 77.4343,
        destinationName: 'SIRT College',
        destinationLatitude: 23.2712,
        destinationLongitude: 77.4981,
        distanceMeters: 8400,
        estimatedDurationSeconds: 1080,
      );

      final created = await provider.addRoute(draft);
      expect(created, isNotNull);
      expect(provider.routes, hasLength(1));

      // Duplicate prevented
      final dup = await provider.addRoute(draft);
      expect(dup, isNull);
      expect(provider.errorMessage, contains('already in your favourites'));

      // Edit custom name
      final updated = await provider.updateRoute(
        created!.id,
        routeName: 'Morning Bus',
      );
      expect(updated, isTrue);
      expect(provider.routes.first.routeName, 'Morning Bus');

      // Search
      provider.setSearchQuery('SIRT');
      expect(provider.filteredRoutes, hasLength(1));
      provider.setSearchQuery('Airport');
      expect(provider.filteredRoutes, isEmpty);
      provider.setSearchQuery('');

      // Delete
      await provider.deleteRoute(created.id);
      expect(provider.routes, isEmpty);
    });
  });
}
