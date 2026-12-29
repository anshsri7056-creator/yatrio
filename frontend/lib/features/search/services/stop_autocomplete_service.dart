import 'dart:async';

import '../../../core/utils/search_normalizer.dart';
import '../../offline_transit/models/route_model.dart';
import '../../offline_transit/models/stop_model.dart';
import '../../offline_transit/repositories/route_repository.dart';
import '../../offline_transit/repositories/stop_repository.dart';

class AutocompleteResult {
  const AutocompleteResult({
    this.stops = const [],
    this.routes = const [],
    this.query = '',
  });

  final List<GtfsStopModel> stops;
  final List<GtfsRouteModel> routes;
  final String query;

  bool get isEmpty => stops.isEmpty && routes.isEmpty;
}

/// Debounced, SQLite-backed autocomplete for Delhi GTFS stops and routes.
/// Ignores stale responses when newer keystrokes arrive.
class StopAutocompleteService {
  StopAutocompleteService({
    required GtfsStopRepository stopRepository,
    required GtfsRouteRepository routeRepository,
    this.debounceDuration = const Duration(milliseconds: 300),
    this.minQueryLength = 2,
    this.maxStopResults = 10,
    this.maxRouteResults = 5,
  })  : _stopRepo = stopRepository,
        _routeRepo = routeRepository;

  final GtfsStopRepository _stopRepo;
  final GtfsRouteRepository _routeRepo;
  final Duration debounceDuration;
  final int minQueryLength;
  final int maxStopResults;
  final int maxRouteResults;

  Timer? _debounceTimer;
  int _latestRequestId = 0;

  void debouncedSearch(
    String rawQuery, {
    bool includeRoutes = true,
    required void Function(AutocompleteResult result) onResult,
    void Function(bool isLoading)? onLoadingChanged,
  }) {
    _debounceTimer?.cancel();
    final query = SearchNormalizer.normalizeQuery(rawQuery);
    if (query.length < minQueryLength) {
      _latestRequestId++;
      onLoadingChanged?.call(false);
      onResult(AutocompleteResult(query: query));
      return;
    }

    onLoadingChanged?.call(true);
    final reqId = ++_latestRequestId;
    _debounceTimer = Timer(debounceDuration, () async {
      final result = await searchNow(query, includeRoutes: includeRoutes);
      if (reqId != _latestRequestId) return;
      onLoadingChanged?.call(false);
      onResult(result);
    });
  }

  Future<AutocompleteResult> searchNow(
    String rawQuery, {
    bool includeRoutes = true,
  }) async {
    final query = SearchNormalizer.normalizeQuery(rawQuery);
    if (query.length < minQueryLength) {
      return AutocompleteResult(query: query);
    }
    final stops = await _stopRepo.searchStops(query, limit: maxStopResults);
    final routes = includeRoutes
        ? await _routeRepo.searchRoutes(query, limit: maxRouteResults)
        : const <GtfsRouteModel>[];
    return AutocompleteResult(
      stops: stops,
      routes: routes,
      query: query,
    );
  }

  void cancelPending() {
    _debounceTimer?.cancel();
    _latestRequestId++;
  }

  void dispose() {
    cancelPending();
  }
}
