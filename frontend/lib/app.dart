import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/routing/app_router.dart';
import 'core/routing/route_names.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/mobile_viewport_frame.dart';
import 'data/repositories/transit_repository.dart';
import 'features/offline_transit/providers/transit_provider.dart';
import 'features/search/providers/search_provider.dart';
import 'models/favourite_route_model.dart';
import 'providers/favourite_provider.dart';
import 'providers/navigation_provider.dart';
import 'providers/voice_assistant_provider.dart';
import 'services/favourite_service.dart';
import 'services/favourite_stop_service.dart';
import 'state/app_state.dart';
import 'state/favourites_state.dart';
import 'state/journey_state.dart';
import 'state/location_provider.dart';
import 'state/map_provider.dart';
import 'state/route_provider.dart';
import 'widgets/sathi_assistant_panel.dart';
import 'widgets/sathi_floating_button.dart';

/// Root Yatrio Flutter application wiring Providers, Material 3 theme, and GoRouter.
class YatrioApp extends StatefulWidget {
  const YatrioApp({
    super.key,
    this.appState,
    this.journeyState,
    this.favouritesState,
    this.locationProvider,
    this.mapProvider,
    this.routeProvider,
    this.favouriteProvider,
    this.navigationProvider,
    this.voiceAssistantProvider,
    this.transitProvider,
    this.initialLocation = RoutePaths.splash,
    this.splashDelay = const Duration(milliseconds: 1400),
  });

  final AppState? appState;
  final JourneyState? journeyState;
  final FavouritesState? favouritesState;
  final LocationProvider? locationProvider;
  final MapProvider? mapProvider;
  final RouteProvider? routeProvider;
  final FavouriteProvider? favouriteProvider;
  final NavigationProvider? navigationProvider;
  final VoiceAssistantProvider? voiceAssistantProvider;
  final TransitProvider? transitProvider;
  final String initialLocation;
  final Duration splashDelay;

  @override
  State<YatrioApp> createState() => _YatrioAppState();
}

class _YatrioAppState extends State<YatrioApp> {
  late final GoRouter _router;
  late final AppState _ownedAppState;
  late final JourneyState _ownedJourneyState;
  late final FavouritesState _ownedFavouritesState;
  late final LocationProvider _ownedLocationProvider;
  late final MapProvider _ownedMapProvider;
  late final RouteProvider _ownedRouteProvider;
  late final FavouriteProvider _ownedFavouriteProvider;
  late final NavigationProvider _ownedNavigationProvider;
  late final VoiceAssistantProvider _ownedVoiceProvider;
  late final TransitProvider _ownedTransitProvider;
  late final SearchProvider _ownedSearchProvider;

  @override
  void initState() {
    super.initState();
    _ownedAppState = widget.appState ?? AppState();
    _ownedJourneyState = widget.journeyState ?? JourneyState();
    _ownedFavouritesState = widget.favouritesState ?? FavouritesState();
    _ownedLocationProvider = widget.locationProvider ?? LocationProvider();
    _ownedMapProvider = widget.mapProvider ?? MapProvider();
    _ownedRouteProvider = widget.routeProvider ?? RouteProvider();
    _ownedFavouriteProvider = widget.favouriteProvider ??
        FavouriteProvider(
          service: FavouriteService(
            authTokenProvider: () async => _ownedAppState.backendAccessToken,
          ),
          stopService: FavouriteStopService(
            authTokenProvider: () async => _ownedAppState.backendAccessToken,
          ),
        );
    _ownedNavigationProvider = widget.navigationProvider ?? NavigationProvider();
    _ownedAppState.addListener(() {
      _ownedNavigationProvider.setAuthToken(_ownedAppState.backendAccessToken);
    });
    _ownedNavigationProvider.setAuthToken(_ownedAppState.backendAccessToken);
    _ownedVoiceProvider =
        widget.voiceAssistantProvider ?? VoiceAssistantProvider();
    _ownedTransitProvider = widget.transitProvider ?? TransitProvider();
    _ownedTransitProvider.initialize();
    _ownedSearchProvider = SearchProvider();
    _ownedSearchProvider.initialize();

    _ownedVoiceProvider.bindNavigationProvider(_ownedNavigationProvider);
    _ownedVoiceProvider.currentLocationTextProvider = () {
      final addr = _ownedLocationProvider.currentAddress;
      if (addr != null) return 'You are near ${addr.shortName}.';
      final coords = _ownedLocationProvider.currentCoordinates;
      if (coords != null) {
        return 'Your current coordinates are ${coords.latitude.toStringAsFixed(4)}, '
            '${coords.longitude.toStringAsFixed(4)}.';
      }
      return 'Location is not available yet. Please enable GPS.';
    };
    _ownedVoiceProvider.onShowFavouritesRequested = () {
      _router.push(RoutePaths.favourites);
    };
    _ownedVoiceProvider.onShowNearbyStopsRequested = () {
      _router.go(RoutePaths.map);
    };
    _ownedVoiceProvider.onEndJourneyRequested = () {
      _ownedRouteProvider.clearRoute();
    };
    _ownedVoiceProvider.onSaveCurrentRouteRequested = () async {
      final route = _ownedRouteProvider.activeRoute;
      final dest = _ownedRouteProvider.selectedDestination;
      if (route == null || dest == null) return false;
      final originName =
          _ownedLocationProvider.currentAddress?.shortName ?? 'Current Location';
      final created = await _ownedFavouriteProvider.addRoute(
        FavouriteRouteModel(
          id: '',
          routeName: '$originName to ${dest.shortName}',
          originName: originName,
          originLatitude: route.origin.latitude,
          originLongitude: route.origin.longitude,
          destinationName: dest.shortName,
          destinationLatitude: dest.latitude,
          destinationLongitude: dest.longitude,
          distanceMeters: route.distanceMeters,
          estimatedDurationSeconds: route.durationSeconds,
        ),
      );
      return created != null;
    };

    _router = createAppRouter(
      initialLocation: widget.initialLocation,
      splashDelay: widget.splashDelay,
    );
  }

  @override
  void dispose() {
    if (widget.appState == null) _ownedAppState.dispose();
    if (widget.journeyState == null) _ownedJourneyState.dispose();
    if (widget.favouritesState == null) _ownedFavouritesState.dispose();
    if (widget.locationProvider == null) _ownedLocationProvider.dispose();
    if (widget.mapProvider == null) _ownedMapProvider.dispose();
    if (widget.routeProvider == null) _ownedRouteProvider.dispose();
    if (widget.favouriteProvider == null) _ownedFavouriteProvider.dispose();
    if (widget.navigationProvider == null) _ownedNavigationProvider.dispose();
    if (widget.voiceAssistantProvider == null) _ownedVoiceProvider.dispose();
    if (widget.transitProvider == null) _ownedTransitProvider.dispose();
    _ownedSearchProvider.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<TransitRepository>(create: (_) => const TransitRepository()),
        ChangeNotifierProvider<AppState>.value(value: _ownedAppState),
        ChangeNotifierProvider<JourneyState>.value(value: _ownedJourneyState),
        ChangeNotifierProvider<FavouritesState>.value(
          value: _ownedFavouritesState,
        ),
        ChangeNotifierProvider<LocationProvider>.value(
          value: _ownedLocationProvider,
        ),
        ChangeNotifierProvider<MapProvider>.value(
          value: _ownedMapProvider,
        ),
        ChangeNotifierProvider<RouteProvider>.value(
          value: _ownedRouteProvider,
        ),
        ChangeNotifierProvider<FavouriteProvider>.value(
          value: _ownedFavouriteProvider,
        ),
        ChangeNotifierProvider<NavigationProvider>.value(
          value: _ownedNavigationProvider,
        ),
        ChangeNotifierProvider<VoiceAssistantProvider>.value(
          value: _ownedVoiceProvider,
        ),
        ChangeNotifierProvider<TransitProvider>.value(
          value: _ownedTransitProvider,
        ),
        ChangeNotifierProvider<SearchProvider>.value(
          value: _ownedSearchProvider,
        ),
      ],
      child: MaterialApp.router(
        title: 'Yatrio',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: _router,
        builder: (context, child) {
          final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
          return MobileViewportFrame(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  children: [
                    child ?? const SizedBox.shrink(),
                    if (!keyboardOpen)
                      SafeArea(
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              left: 16,
                              right: 16,
                              bottom: 92,
                            ),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: constraints.maxWidth - 32,
                                maxHeight: constraints.maxHeight - 108,
                              ),
                              child: const Column(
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
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}
