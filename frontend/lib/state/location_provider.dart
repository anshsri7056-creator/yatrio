import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../core/constants/api_constants.dart';
import '../core/database/database_helper.dart';
import '../core/errors/osm_exceptions.dart';
import '../data/models/location_model.dart';
import '../data/repositories/location_repository.dart';
import '../data/repositories/transit_repository.dart';
import '../features/offline_transit/repositories/stop_repository.dart';

/// Manages real-time GPS coordinates, reverse-geocoded address, debounced
/// Nominatim destination search, and network connectivity state.
class LocationProvider extends ChangeNotifier {
  LocationProvider({
    LocationRepository? repository,
    GtfsStopRepository? gtfsStopRepository,
    TransitRepository? fallbackTransitRepository,
  })  : _repository = repository ?? LocationRepository(),
        _gtfsStopRepo = gtfsStopRepository ??
            GtfsStopRepository(dbHelper: DatabaseHelper()),
        _fallbackTransitRepo =
            fallbackTransitRepository ?? const TransitRepository() {
    _initConnectivity();
  }

  final LocationRepository _repository;
  final GtfsStopRepository _gtfsStopRepo;
  final TransitRepository _fallbackTransitRepo;
  StreamSubscription<LatLng>? _gpsSubscription;
  StreamSubscription<bool>? _connectivitySubscription;
  Timer? _debounceTimer;

  LatLng? _currentCoordinates;
  LatLng? get currentCoordinates => _currentCoordinates;

  LocationModel? _currentAddress;
  LocationModel? get currentAddress => _currentAddress;

  bool _isDetectingLocation = false;
  bool get isDetectingLocation => _isDetectingLocation;

  String? _locationError;
  String? get locationError => _locationError;

  bool _isPermissionPermanent = false;
  bool get isPermissionPermanent => _isPermissionPermanent;

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  List<LocationModel> _searchResults = const [];
  List<LocationModel> get searchResults => _searchResults;

  List<LocationModel> _recentSearches = const [];
  List<LocationModel> get recentSearches => _recentSearches;

  bool _isSearching = false;
  bool get isSearching => _isSearching;

  String? _searchError;
  String? get searchError => _searchError;

  Future<void> _initConnectivity() async {
    _isOnline = await _repository.isOnline();
    _recentSearches = await _repository.getRecentSearches();
    _connectivitySubscription = _repository.onConnectivityChanged.listen((online) {
      if (_isOnline != online) {
        _isOnline = online;
        notifyListeners();
      }
    });
    notifyListeners();
  }

  /// Requests foreground GPS permission and fetches the device's current coordinates.
  Future<LatLng?> detectCurrentLocation({bool reverseLookup = true}) async {
    if (_isDetectingLocation) return _currentCoordinates;
    _isDetectingLocation = true;
    _locationError = null;
    _isPermissionPermanent = false;
    notifyListeners();

    try {
      final coords = await _repository.getCurrentPosition();
      _currentCoordinates = coords;
      if (reverseLookup) {
        _currentAddress = await _repository.reverseGeocode(
          coords.latitude,
          coords.longitude,
        );
      }
      _startLiveTracking();
      return coords;
    } on LocationAccessException catch (e) {
      _locationError = e.message;
      _isPermissionPermanent = e.isPermanent;
      return null;
    } finally {
      _isDetectingLocation = false;
      notifyListeners();
    }
  }

  void _startLiveTracking() {
    _gpsSubscription?.cancel();
    try {
      _gpsSubscription = _repository.watchPosition().listen(
        (coords) {
          _currentCoordinates = coords;
          notifyListeners();
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  /// Debounced Nominatim search (500ms) to respect public API usage limits.
  void searchPlacesDebounced(String query) {
    _debounceTimer?.cancel();
    final trimmed = query.trim();
    if (trimmed.length < 3) {
      _searchResults = const [];
      _searchError = null;
      _isSearching = false;
      notifyListeners();
      return;
    }

    _isSearching = true;
    _searchError = null;
    notifyListeners();

    _debounceTimer = Timer(ApiConstants.searchDebounce, () {
      searchPlacesNow(trimmed);
    });
  }

  Future<List<LocationModel>> searchPlacesNow(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      _searchResults = const [];
      _searchError = null;
      _isSearching = false;
      notifyListeners();
      return const [];
    }

    _isSearching = true;
    _searchError = null;
    notifyListeners();

    try {
      final results = await _repository.searchPlaces(trimmed);
      if (results.isNotEmpty) {
        _searchResults = results;
        _recentSearches = await _repository.getRecentSearches();
        return results;
      }
      final staticResults = await _searchStaticDelhiStops(trimmed);
      _searchResults = staticResults;
      return staticResults;
    } on OsmException {
      // Silently fall back to local static Delhi GTFS data without surfacing an error in UI.
      final staticResults = await _searchStaticDelhiStops(trimmed);
      _searchResults = staticResults;
      _searchError = null;
      return staticResults;
    } catch (_) {
      final staticResults = await _searchStaticDelhiStops(trimmed);
      _searchResults = staticResults;
      _searchError = null;
      return staticResults;
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  Future<List<LocationModel>> _searchStaticDelhiStops(String query) async {
    try {
      final gtfsStops = await _gtfsStopRepo.searchStops(query, limit: 15);
      if (gtfsStops.isNotEmpty) {
        return gtfsStops
            .map(
              (s) => LocationModel(
                displayName: '${s.stopName}, Delhi',
                shortName: s.stopName,
                latitude: s.stopLat,
                longitude: s.stopLon,
                addressLine: 'Delhi NCR',
              ),
            )
            .toList(growable: false);
      }
    } catch (_) {}

    final fallbackStops = _fallbackTransitRepo.searchStops(query);
    return fallbackStops
        .map(
          (s) => LocationModel(
            displayName: '${s.name}, ${s.area}',
            shortName: s.name,
            latitude: 28.40 + (1.0 - s.mapPoint.dy) * 0.50,
            longitude: 76.80 + s.mapPoint.dx * 0.60,
            addressLine: s.area,
          ),
        )
        .toList(growable: false);
  }

  void clearSearch() {
    _debounceTimer?.cancel();
    _searchResults = const [];
    _searchError = null;
    _isSearching = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _gpsSubscription?.cancel();
    _connectivitySubscription?.cancel();
    super.dispose();
  }
}
