import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/bus_route.dart';
import '../../data/repositories/transit_repository.dart';
import '../../features/alerts/presentation/next_stop_alert_screen.dart';
import '../../features/auth/presentation/sign_in_screen.dart';
import '../../features/auth/presentation/sign_up_screen.dart';
import '../../features/city_selection/presentation/city_selection_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/journey/presentation/my_journey_screen.dart';
import '../../features/map/presentation/live_bus_tracking_screen.dart';
import '../../features/map/presentation/map_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/routes/presentation/bus_details_screen.dart';
import '../../features/routes/presentation/route_results_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/splash/presentation/gtfs_import_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../screens/favourites/favourite_routes_screen.dart';
import '../../screens/navigation/active_navigation_screen.dart';
import '../widgets/app_bottom_navigation.dart';
import 'route_names.dart';

/// Builds the application's GoRouter with a 4-branch bottom-navigation shell
/// and full-screen pushed flows above the shell.
GoRouter createAppRouter({
  String initialLocation = RoutePaths.splash,
  Duration splashDelay = const Duration(milliseconds: 1400),
}) {
  const repo = TransitRepository();

  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        name: RouteNames.splash,
        path: RoutePaths.splash,
        builder: (_, _) => SplashScreen(autoNavigateDelay: splashDelay),
      ),
      GoRoute(
        name: RouteNames.gtfsImport,
        path: RoutePaths.gtfsImport,
        builder: (_, _) => const GtfsImportScreen(),
      ),
      GoRoute(
        name: RouteNames.onboarding,
        path: RoutePaths.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        name: RouteNames.citySelection,
        path: RoutePaths.citySelection,
        builder: (_, _) => const CitySelectionScreen(),
      ),
      GoRoute(
        name: RouteNames.signIn,
        path: RoutePaths.signIn,
        builder: (_, _) => const SignInScreen(),
      ),
      GoRoute(
        name: RouteNames.signUp,
        path: RoutePaths.signUp,
        builder: (_, _) => const SignUpScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return Scaffold(
            body: navigationShell,
            bottomNavigationBar: AppBottomNavigation(
              navigationShell: navigationShell,
            ),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: RouteNames.home,
                path: RoutePaths.home,
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: RouteNames.map,
                path: RoutePaths.map,
                builder: (_, state) {
                  final extra = state.extra;
                  return MapScreen(
                    initialRoute: extra is BusRoute ? extra : null,
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: RouteNames.myJourney,
                path: RoutePaths.myJourney,
                builder: (_, _) => const MyJourneyScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: RouteNames.settings,
                path: RoutePaths.settings,
                builder: (_, _) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        name: RouteNames.routeResults,
        path: RoutePaths.routeResults,
        builder: (_, state) {
          final dest = state.extra is String ? state.extra as String : 'Kashmere Gate';
          return RouteResultsScreen(destination: dest);
        },
      ),
      GoRoute(
        name: RouteNames.busDetails,
        path: RoutePaths.busDetails,
        builder: (_, state) {
          final route = state.extra is BusRoute
              ? state.extra as BusRoute
              : repo.getAllRoutes().first;
          return BusDetailsScreen(route: route);
        },
      ),
      GoRoute(
        name: RouteNames.navigation,
        path: RoutePaths.navigation,
        builder: (_, _) => const ActiveNavigationScreen(),
      ),
      GoRoute(
        name: RouteNames.nextStopAlert,
        path: RoutePaths.nextStopAlert,
        builder: (_, _) => const NextStopAlertScreen(),
      ),
      GoRoute(
        name: RouteNames.liveTracking,
        path: RoutePaths.liveTracking,
        builder: (_, state) {
          final routeId = state.extra is String
              ? state.extra as String
              : 'route_12a';
          return LiveBusTrackingScreen(routeId: routeId);
        },
      ),
      GoRoute(
        name: RouteNames.favourites,
        path: RoutePaths.favourites,
        builder: (_, _) => const FavouriteRoutesScreen(),
      ),
    ],
  );
}
