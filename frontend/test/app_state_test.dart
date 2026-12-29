import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yatrio/data/repositories/transit_repository.dart';
import 'package:yatrio/data/sources/mock_yatrio_data.dart';
import 'package:yatrio/state/app_state.dart';
import 'package:yatrio/state/favourites_state.dart';
import 'package:yatrio/state/journey_state.dart';

void main() {
  group('TransitRepository', () {
    const repo = TransitRepository();

    test('searchStops filters Delhi stops case-insensitively', () {
      final matches = repo.searchStops('kashmere');
      expect(matches.map((s) => s.id), contains('kashmere_gate'));

      final empty = repo.searchStops('nonexistent_place_xyz');
      expect(empty, isEmpty);
    });

    test('getRoutesForDestination(Kashmere Gate) returns seeded 102A and 764', () {
      final routes = repo.getRoutesForDestination('Kashmere Gate');
      expect(routes.length, 2);
      expect(routes[0].busNumber, '102A');
      expect(routes[0].durationMinutes, 32);
      expect(routes[0].boardingStopName, 'Rohini Sec 22');
      expect(routes[0].stopCount, 12);
      expect(routes[0].walkingDistanceKm, 0.4);

      expect(routes[1].busNumber, '764');
      expect(routes[1].durationMinutes, 35);
    });

    test('getRoutesForDestination returns empty for unserved Dwarka', () {
      expect(repo.getRoutesForDestination('Dwarka'), isEmpty);
    });

    test(
      'getLiveBusStatus advances deterministically across refresh steps',
      () {
        final s0 = repo.getLiveBusStatus('route_102a', stepOffset: 0);
        final s1 = repo.getLiveBusStatus('route_102a', stepOffset: 1);
        expect(s0.etaMinutes, 2);
        expect(s0.distanceMeters, 800);
        expect(s1.etaMinutes, isNot(equals(s0.etaMinutes)));
        expect(
          s1.primaryMarkerProgress,
          isNot(equals(s0.primaryMarkerProgress)),
        );
      },
    );
  });

  group('AppState', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test(
      'initializes defaults and persists onboarding, city, language, and user',
      () async {
        final appState = AppState();
        await appState.initialize();

        expect(appState.onboardingCompleted, isFalse);
        expect(appState.selectedCityId, 'delhi');
        expect(appState.languageCode, 'en');
        expect(appState.currentUser.isGuest, isTrue);

        await appState.completeOnboarding(cityId: 'delhi');
        expect(appState.onboardingCompleted, isTrue);

        await appState.setLanguage('hi');
        expect(appState.languageCode, 'hi');

        appState.toggleDownloadMaps(immediate: true);
        expect(appState.offlineMapsDownloaded, isTrue);

        await appState.signInDemo(
          email: 'aarav@gmail.com',
          displayName: 'Aarav Sharma',
        );
        expect(appState.currentUser.isGuest, isFalse);
        expect(appState.currentUser.name, 'Aarav Sharma');

        await appState.signOutDemo();
        expect(appState.currentUser.isGuest, isTrue);
      },
    );
  });

  group('FavouritesState', () {
    test('seeds 4 stops and toggles without duplicates', () {
      final favs = FavouritesState();
      expect(
        favs.savedStopIds,
        equals([
          'kashmere_gate',
          'rohini_sec_22',
          'connaught_place',
          'anand_vihar',
        ]),
      );

      favs.saveRouteIfAbsent('route_102a');
      expect(favs.savedRouteIds.where((id) => id == 'route_102a').length, 1);

      final removed = favs.toggleRoute('route_102a');
      expect(removed, isFalse);
      expect(favs.isRouteSaved('route_102a'), isFalse);

      final added = favs.toggleRoute('route_764');
      expect(added, isTrue);
      expect(favs.isRouteSaved('route_764'), isTrue);
    });
  });

  group('JourneyState', () {
    test('handles start, pause/resume, single alert per stop, and endRide', () {
      final journey = JourneyState(autoStartTicker: false);
      final route12A = MockYatrioData.routes.first;

      journey.startNavigation(route12A);
      expect(journey.hasActiveJourney, isTrue);
      final initialProgress = journey.progress;

      journey.togglePause();
      expect(journey.isPaused, isTrue);
      journey.advanceSimulation(step: 0.20);
      expect(journey.progress, initialProgress);

      journey.togglePause();
      expect(journey.isPaused, isFalse);

      // Advance until nextStopDistanceMeters drops into <= 350 threshold
      for (int i = 0; i < 10; i++) {
        journey.advanceSimulation(step: 0.04);
        if (journey.pendingAutoAlert) break;
      }
      expect(journey.pendingAutoAlert, isTrue);

      journey.acknowledgeAlert();
      expect(journey.pendingAutoAlert, isFalse);
      journey.advanceSimulation(step: 0.01);
      expect(journey.pendingAutoAlert, isFalse);

      final completed = journey.endRide();
      expect(completed, isNotNull);
      expect(journey.hasActiveJourney, isFalse);
      expect(journey.completedJourneys.length, 1);
      expect(journey.completedJourneys.first.route.busNumber, '102A');
    });
  });
}
