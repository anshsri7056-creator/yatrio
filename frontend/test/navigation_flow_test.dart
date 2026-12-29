import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yatrio/app.dart';
import 'package:yatrio/core/routing/route_names.dart';
import 'package:yatrio/core/theme/app_text_styles.dart';
import 'package:yatrio/data/models/location_model.dart';
import 'package:yatrio/data/models/route_model.dart';
import 'package:yatrio/data/repositories/location_repository.dart';
import 'package:yatrio/data/repositories/route_repository.dart';
import 'package:yatrio/state/app_state.dart';
import 'package:yatrio/state/favourites_state.dart';
import 'package:yatrio/state/journey_state.dart';
import 'package:yatrio/state/location_provider.dart';
import 'package:yatrio/state/route_provider.dart';

class _TestLocationRepository extends LocationRepository {
  @override
  Future<bool> isOnline() async => true;

  @override
  Stream<bool> get onConnectivityChanged => const Stream<bool>.empty();

  @override
  Future<LatLng> getCurrentPosition() async => const LatLng(28.6139, 77.2090);

  @override
  Future<LocationModel?> reverseGeocode(double lat, double lng) async {
    return LocationModel(
      displayName: 'Connaught Place, New Delhi',
      shortName: 'Connaught Place',
      latitude: lat,
      longitude: lng,
    );
  }

  @override
  Future<List<LocationModel>> searchPlaces(String query) async {
    return const [
      LocationModel(
        displayName: 'Kashmere Gate ISBT, North Delhi',
        shortName: 'Kashmere Gate',
        addressLine: 'North Delhi',
        latitude: 28.6675,
        longitude: 77.2282,
        osmId: 101,
      ),
    ];
  }

  @override
  Future<List<LocationModel>> getRecentSearches() async => const [];
}

class _TestRouteRepository extends RouteRepository {
  @override
  Future<OsmRouteModel> getRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    return OsmRouteModel(
      origin: origin,
      destination: destination,
      polylinePoints: [origin, destination],
      distanceMeters: 5200,
      durationSeconds: 780,
      summary: 'Link Road',
    );
  }
}

void main() {
  setUpAll(() {
    AppTextStyles.useGoogleFonts = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'yatrio_onboarding_complete': true,
    });
  });

  Future<void> pumpAppAtHome(
    WidgetTester tester, {
    AppState? appState,
    JourneyState? journeyState,
    FavouritesState? favouritesState,
    LocationProvider? locationProvider,
    RouteProvider? routeProvider,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final ownedApp = appState ?? AppState();
    await ownedApp.initialize();
    final ownedJourney = journeyState ?? JourneyState(autoStartTicker: false);
    final ownedFavs = favouritesState ?? FavouritesState();
    final ownedLoc =
        locationProvider ?? LocationProvider(repository: _TestLocationRepository());
    final ownedRoute =
        routeProvider ?? RouteProvider(routeRepository: _TestRouteRepository());

    addTearDown(() {
      if (appState == null) ownedApp.dispose();
      if (journeyState == null) ownedJourney.dispose();
      if (favouritesState == null) ownedFavs.dispose();
      if (locationProvider == null) ownedLoc.dispose();
      if (routeProvider == null) ownedRoute.dispose();
    });

    await tester.pumpWidget(
      YatrioApp(
        appState: ownedApp,
        journeyState: ownedJourney,
        favouritesState: ownedFavs,
        locationProvider: ownedLoc,
        routeProvider: ownedRoute,
        initialLocation: RoutePaths.home,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'OSM search-to-navigation flow: search Kashmere Gate -> Map -> OSRM Route -> Navigation',
    (WidgetTester tester) async {
      await pumpAppAtHome(tester);

      // Search Kashmere Gate via Nominatim (mocked in test) and tap suggestion
      await tester.enterText(
        find.byKey(const Key('home_search_field')),
        'Kashmere Gate',
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('search_suggestion_101_0')));
      await tester.pumpAndSettle();

      // Should land on MapScreen with OSRM route info & Start Navigation button
      expect(find.text('Kashmere Gate'), findsWidgets);
      expect(find.textContaining('5.2 km'), findsOneWidget);
      expect(find.text('Start Navigation'), findsOneWidget);

      await tester.tap(find.text('Start Navigation'));
      await tester.pumpAndSettle();

      expect(find.text('End Journey'), findsOneWidget);
      await tester.tap(find.text('End Journey'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Favourites, Live Tracking refresh, Sathi, and Settings flows work',
    (WidgetTester tester) async {
      await pumpAppAtHome(tester);

      // Open Favourite Routes
      await tester.tap(find.byKey(const Key('home_favourites_card')));
      await tester.pumpAndSettle();
      expect(find.text('Favourite Routes'), findsOneWidget);
      expect(find.text('No favourite routes yet'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Open Live Bus Tracking and verify OSM nearby stops card
      await tester.tap(find.byKey(const Key('home_live_buses_card')));
      await tester.pumpAndSettle();
      expect(find.text('Live Bus Tracking'), findsOneWidget);
      expect(find.text('Nearby Transit Stops'), findsOneWidget);
      expect(find.text('Refresh GPS & Stops'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Open floating Sathi panel and close it
      await tester.tap(find.byKey(const Key('sathi_floating_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sathi_assistant_panel')), findsOneWidget);

      await tester.tap(find.byKey(const Key('sathi_panel_close_button')));
      await tester.pumpAndSettle();

      // Switch to Settings tab and change language to Hindi
      await tester.tap(find.byKey(const Key('bottom_nav_3')));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsWidgets);

      await tester.tap(find.byKey(const Key('settings_language_tile')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('lang_option_hi')));
      await tester.pumpAndSettle();
      expect(find.text('सेटिंग्स'), findsWidgets);
    },
  );

  testWidgets(
    'Sign In and Sign Up validate fields locally and update user greeting',
    (WidgetTester tester) async {
      await pumpAppAtHome(tester);

      // Open Drawer -> Sign In
      await tester.tap(find.byKey(const Key('home_menu_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      // Submit empty form -> inline validation errors
      await tester.tap(find.byKey(const Key('signin_submit_button')));
      await tester.pump();
      expect(
        find.text('Please enter your Gmail or email address'),
        findsOneWidget,
      );

      // Switch to Sign Up and submit valid form
      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('signup_name_field')),
        'Aarav',
      );
      await tester.enterText(
        find.byKey(const Key('signup_email_field')),
        'aarav@gmail.com',
      );
      await tester.enterText(
        find.byKey(const Key('signup_password_field')),
        'secret123',
      );
      await tester.enterText(
        find.byKey(const Key('signup_confirm_field')),
        'secret123',
      );
      await tester.tap(find.byKey(const Key('signup_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Hello Aarav!'), findsOneWidget);
    },
  );
}
