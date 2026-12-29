import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../core/constants/api_constants.dart';
import '../core/errors/osm_exceptions.dart';
import '../data/models/osm_bus_stop_model.dart';
import '../data/repositories/bus_stop_repository.dart';

/// Manages nearby Overpass bus stop discovery, selected stop inspection, and map tracking state.
class MapProvider extends ChangeNotifier {
  MapProvider({BusStopRepository? busStopRepository})
      : _busStopRepository = busStopRepository ?? BusStopRepository();

  final BusStopRepository _busStopRepository;

  List<OsmBusStopModel> _nearbyStops = const [];
  List<OsmBusStopModel> get nearbyStops => _nearbyStops;

  OsmBusStopModel? _selectedStop;
  OsmBusStopModel? get selectedStop => _selectedStop;

  bool _isLoadingStops = false;
  bool get isLoadingStops => _isLoadingStops;

  String? _stopsError;
  String? get stopsError => _stopsError;

  bool _followUser = true;
  bool get followUser => _followUser;

  bool _showNearbyStops = true;
  bool get showNearbyStops => _showNearbyStops;

  int _radiusMeters = ApiConstants.defaultBusStopRadiusMeters;
  int get radiusMeters => _radiusMeters;

  LatLng? _lastFetchedCenter;
  static const Distance _distance = Distance();

  void setFollowUser(bool follow) {
    if (_followUser == follow) return;
    _followUser = follow;
    notifyListeners();
  }

  void toggleNearbyStops() {
    _showNearbyStops = !_showNearbyStops;
    notifyListeners();
  }

  Future<void> setRadiusMeters(int radius, {LatLng? recenter}) async {
    if (_radiusMeters == radius) return;
    _radiusMeters = radius;
    notifyListeners();
    if (recenter != null) {
      await loadNearbyBusStops(recenter, force: true, radiusMeters: radius);
    }
  }

  void selectStop(OsmBusStopModel? stop) {
    _selectedStop = stop;
    notifyListeners();
  }

  /// Fetches Overpass bus stops around [center] while avoiding redundant repeated queries.
  Future<void> loadNearbyBusStops(
    LatLng center, {
    bool force = false,
    int? radiusMeters,
  }) async {
    final effectiveRadius = radiusMeters ?? _radiusMeters;
    if (!force && _lastFetchedCenter != null && _nearbyStops.isNotEmpty) {
      final movedMeters = _distance.as(LengthUnit.Meter, _lastFetchedCenter!, center);
      if (movedMeters < 250) return;
    }

    _isLoadingStops = true;
    _stopsError = null;
    notifyListeners();

    try {
      _nearbyStops = await _busStopRepository.getNearbyBusStops(
        latitude: center.latitude,
        longitude: center.longitude,
        radiusMeters: effectiveRadius,
      );
      _lastFetchedCenter = center;
    } on OsmException catch (e) {
      _stopsError = e.message;
    } finally {
      _isLoadingStops = false;
      notifyListeners();
    }
  }
}
