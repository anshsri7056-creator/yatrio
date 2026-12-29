import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/database/database_helper.dart';
import '../../offline_transit/models/offline_journey_option.dart';
import '../../offline_transit/models/route_model.dart';
import '../../offline_transit/models/stop_model.dart';
import '../../offline_transit/repositories/route_repository.dart';
import '../../offline_transit/repositories/schedule_repository.dart';
import '../../offline_transit/repositories/stop_repository.dart';
import '../../offline_transit/services/offline_route_service.dart';
import '../services/search_history_service.dart';
import '../services/stop_autocomplete_service.dart';

enum SearchFieldTarget { from, to }

/// Coordinates independent FROM/TO Delhi GTFS stop autocomplete, recent
/// searches, swap/clear actions, and offline journey planning.
class SearchProvider extends ChangeNotifier {
  SearchProvider({
    DatabaseHelper? dbHelper,
    StopAutocompleteService? autocompleteService,
    OfflineRouteService? routeService,
    SearchHistoryService? historyService,
  })  : _dbHelper = dbHelper ?? DatabaseHelper(),
        _historyService = historyService ?? SearchHistoryService() {
    final stopRepo = GtfsStopRepository(dbHelper: _dbHelper);
    final routeRepo = GtfsRouteRepository(dbHelper: _dbHelper);
    final schedRepo = GtfsScheduleRepository(dbHelper: _dbHelper);
    _autocomplete = autocompleteService ??
        StopAutocompleteService(
          stopRepository: stopRepo,
          routeRepository: routeRepo,
        );
    _routeService = routeService ??
        OfflineRouteService(
          dbHelper: _dbHelper,
          stopRepository: stopRepo,
          scheduleRepository: schedRepo,
        );
  }

  final DatabaseHelper _dbHelper;
  final SearchHistoryService _historyService;
  late final StopAutocompleteService _autocomplete;
  late final OfflineRouteService _routeService;

  GtfsStopModel? _fromStop;
  GtfsStopModel? get fromStop => _fromStop;

  LatLng? _fromGpsCoords;
  LatLng? get fromGpsCoords => _fromGpsCoords;
  bool get usingCurrentLocationForFrom =>
      _fromStop == null && _fromGpsCoords != null;

  GtfsStopModel? _toStop;
  GtfsStopModel? get toStop => _toStop;

  SearchFieldTarget _activeTarget = SearchFieldTarget.to;
  SearchFieldTarget get activeTarget => _activeTarget;

  AutocompleteResult _suggestions = const AutocompleteResult();
  AutocompleteResult get suggestions => _suggestions;

  bool _isSearchingStops = false;
  bool get isSearchingStops => _isSearchingStops;

  bool _isPlanningJourneys = false;
  bool get isPlanningJourneys => _isPlanningJourneys;

  String? _validationError;
  String? get validationError => _validationError;

  List<GtfsStopModel> _recentStops = const [];
  List<GtfsStopModel> get recentStops => _recentStops;

  List<OfflineJourneyOption> _journeyResults = const [];
  List<OfflineJourneyOption> get journeyResults => _journeyResults;

  Future<void> initialize() async {
    _recentStops = await _historyService.loadRecentStops();
    notifyListeners();
  }

  void setActiveTarget(SearchFieldTarget target) {
    if (_activeTarget == target) return;
    _activeTarget = target;
    _suggestions = const AutocompleteResult();
    notifyListeners();
  }

  void onQueryChanged(String query, SearchFieldTarget target) {
    _activeTarget = target;
    _validationError = null;
    _autocomplete.debouncedSearch(
      query,
      includeRoutes: true,
      onLoadingChanged: (loading) {
        _isSearchingStops = loading;
        notifyListeners();
      },
      onResult: (result) {
        _suggestions = result;
        notifyListeners();
      },
    );
  }

  Future<void> selectStop(
    GtfsStopModel stop, {
    SearchFieldTarget? target,
  }) async {
    final effectiveTarget = target ?? _activeTarget;
    _validationError = null;
    if (effectiveTarget == SearchFieldTarget.from) {
      _fromStop = stop;
      _fromGpsCoords = null;
    } else {
      _toStop = stop;
    }
    _suggestions = const AutocompleteResult();
    _recentStops = await _historyService.addRecentStop(stop);
    notifyListeners();
  }

  void useCurrentLocationAsFrom(LatLng coords) {
    _fromStop = null;
    _fromGpsCoords = coords;
    _validationError = null;
    _suggestions = const AutocompleteResult();
    notifyListeners();
  }

  void clearFrom() {
    _fromStop = null;
    _fromGpsCoords = null;
    _validationError = null;
    _suggestions = const AutocompleteResult();
    notifyListeners();
  }

  void clearTo() {
    _toStop = null;
    _validationError = null;
    _suggestions = const AutocompleteResult();
    notifyListeners();
  }

  void swapStops() {
    final oldFrom = _fromStop;
    final oldTo = _toStop;
    _fromStop = oldTo;
    _toStop = oldFrom;
    if (oldTo != null) {
      _fromGpsCoords = null;
    }
    _validationError = null;
    _suggestions = const AutocompleteResult();
    notifyListeners();
  }

  void clearSuggestions() {
    _autocomplete.cancelPending();
    _isSearchingStops = false;
    _suggestions = const AutocompleteResult();
    notifyListeners();
  }

  /// Finds valid offline GTFS journeys between FROM and TO stops/coordinates.
  Future<List<OfflineJourneyOption>> findJourneys({
    int? weekday,
    String? serviceDate,
    int? departureAfterSeconds,
  }) async {
    final to = _toStop;
    if (to == null) {
      _validationError = 'Please select a destination bus stop.';
      notifyListeners();
      return const [];
    }

    if (_fromStop != null && _fromStop!.stopId == to.stopId) {
      _validationError =
          'Origin and destination stops are the same. Please choose different stops.';
      _journeyResults = const [];
      notifyListeners();
      return const [];
    }

    _validationError = null;
    _isPlanningJourneys = true;
    notifyListeners();

    try {
      if (_fromStop != null) {
        _journeyResults = await _routeService.findRoutesBetweenStops(
          origin: _fromStop!,
          destination: to,
          weekday: weekday,
          serviceDate: serviceDate,
          departureAfterSeconds: departureAfterSeconds,
        );
      } else if (_fromGpsCoords != null) {
        _journeyResults = await _routeService.findRoutesFromCoordinates(
          originLat: _fromGpsCoords!.latitude,
          originLon: _fromGpsCoords!.longitude,
          destination: to,
          weekday: weekday,
          serviceDate: serviceDate,
          departureAfterSeconds: departureAfterSeconds,
        );
      } else {
        _validationError = 'Please select a starting stop or enable GPS.';
        _journeyResults = const [];
      }
      return _journeyResults;
    } catch (_) {
      _validationError = 'Unable to search offline routes right now.';
      _journeyResults = const [];
      return const [];
    } finally {
      _isPlanningJourneys = false;
      notifyListeners();
    }
  }

  /// Helper for route-suggestion selection: opens route details or searches stops.
  List<GtfsRouteModel> get matchingRoutes => _suggestions.routes;

  @override
  void dispose() {
    _autocomplete.dispose();
    super.dispose();
  }
}
