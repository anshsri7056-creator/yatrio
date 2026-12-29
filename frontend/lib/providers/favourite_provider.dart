import 'package:flutter/foundation.dart';

import '../models/favourite_route_model.dart';
import '../models/favourite_stop_model.dart';
import '../services/favourite_service.dart';
import '../services/favourite_stop_service.dart';

/// Manages saved favourite routes and favourite bus stops with CRUD, search, and offline persistence.
class FavouriteProvider extends ChangeNotifier {
  FavouriteProvider({
    FavouriteService? service,
    FavouriteStopService? stopService,
  })  : _service = service ?? FavouriteService(),
        _stopService = stopService ?? FavouriteStopService();

  final FavouriteService _service;
  final FavouriteStopService _stopService;

  List<FavouriteRouteModel> _routes = const [];
  List<FavouriteRouteModel> get routes => _routes;

  List<FavouriteStopModel> _stops = const [];
  List<FavouriteStopModel> get stops => _stops;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<FavouriteRouteModel> get filteredRoutes {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _routes;
    return _routes
        .where(
          (r) =>
              r.routeName.toLowerCase().contains(q) ||
              r.originName.toLowerCase().contains(q) ||
              r.destinationName.toLowerCase().contains(q),
        )
        .toList(growable: false);
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  bool isSaved(double oLat, double oLng, double dLat, double dLng) {
    return _routes.any(
      (r) =>
          (r.originLatitude - oLat).abs() < 0.0005 &&
          (r.originLongitude - oLng).abs() < 0.0005 &&
          (r.destinationLatitude - dLat).abs() < 0.0005 &&
          (r.destinationLongitude - dLng).abs() < 0.0005,
    );
  }

  Future<void> loadRoutes() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _routes = await _service.listRoutes();
      _stops = await _stopService.listStops();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool isStopSaved(int osmId) =>
      osmId != 0 && _stops.any((s) => s.osmId == osmId);

  Future<FavouriteStopModel?> addStop(FavouriteStopModel draft) async {
    _errorMessage = null;
    try {
      final created = await _stopService.addStop(draft);
      _stops = [created, ..._stops];
      notifyListeners();
      return created;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<void> deleteStop(String id) async {
    _errorMessage = null;
    try {
      await _stopService.deleteStop(id);
      _stops = _stops.where((s) => s.id != id).toList(growable: false);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<FavouriteRouteModel?> addRoute(FavouriteRouteModel draft) async {
    _errorMessage = null;
    try {
      final created = await _service.addRoute(draft);
      _routes = [created, ..._routes];
      notifyListeners();
      return created;
    } on DuplicateFavouriteException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateRoute(
    String id, {
    String? routeName,
    Map<String, dynamic>? preferences,
  }) async {
    _errorMessage = null;
    try {
      final updated = await _service.updateRoute(
        id,
        routeName: routeName,
        preferences: preferences,
      );
      _routes = _routes
          .map((r) => r.id == id ? updated : r)
          .toList(growable: false);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> deleteRoute(String id) async {
    _errorMessage = null;
    try {
      await _service.deleteRoute(id);
      _routes = _routes.where((r) => r.id != id).toList(growable: false);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }
}
