/// Named route identifiers and paths for go_router navigation.
abstract final class RouteNames {
  static const String splash = 'splash';
  static const String gtfsImport = 'gtfsImport';
  static const String onboarding = 'onboarding';
  static const String citySelection = 'citySelection';
  static const String signIn = 'signIn';
  static const String signUp = 'signUp';

  // Bottom navigation shell destinations
  static const String home = 'home';
  static const String map = 'map';
  static const String myJourney = 'myJourney';
  static const String settings = 'settings';

  // Full-screen pushed flows
  static const String routeResults = 'routeResults';
  static const String busDetails = 'busDetails';
  static const String navigation = 'navigation';
  static const String nextStopAlert = 'nextStopAlert';
  static const String liveTracking = 'liveTracking';
  static const String favourites = 'favourites';
}

abstract final class RoutePaths {
  static const String splash = '/splash';
  static const String gtfsImport = '/gtfs-import';
  static const String onboarding = '/onboarding';
  static const String citySelection = '/city-selection';
  static const String signIn = '/sign-in';
  static const String signUp = '/sign-up';

  static const String home = '/home';
  static const String map = '/map';
  static const String myJourney = '/journey';
  static const String settings = '/settings';

  static const String routeResults = '/routes';
  static const String busDetails = '/bus-details';
  static const String navigation = '/navigation';
  static const String nextStopAlert = '/next-stop-alert';
  static const String liveTracking = '/live-tracking';
  static const String favourites = '/favourites';
}
