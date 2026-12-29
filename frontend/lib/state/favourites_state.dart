import 'package:flutter/foundation.dart';

import '../data/sources/mock_yatrio_data.dart';

/// Synchronizes favourite bus stops and routes across Favourites, Search, and Bus Details.
class FavouritesState extends ChangeNotifier {
  FavouritesState({List<String>? initialStopIds, List<String>? initialRouteIds})
    : _savedStopIds = List<String>.from(
        initialStopIds ?? MockYatrioData.defaultFavouriteStopIds,
      ),
      _savedRouteIds = List<String>.from(
        initialRouteIds ?? MockYatrioData.defaultFavouriteRouteIds,
      );

  final List<String> _savedStopIds;
  final List<String> _savedRouteIds;

  List<String> get savedStopIds => List.unmodifiable(_savedStopIds);
  List<String> get savedRouteIds => List.unmodifiable(_savedRouteIds);

  bool isStopSaved(String stopId) => _savedStopIds.contains(stopId);
  bool isRouteSaved(String routeId) => _savedRouteIds.contains(routeId);

  bool toggleStop(String stopId) {
    if (_savedStopIds.contains(stopId)) {
      _savedStopIds.remove(stopId);
      notifyListeners();
      return false;
    } else {
      _savedStopIds.add(stopId);
      notifyListeners();
      return true;
    }
  }

  bool toggleRoute(String routeId) {
    if (_savedRouteIds.contains(routeId)) {
      _savedRouteIds.remove(routeId);
      notifyListeners();
      return false;
    } else {
      _savedRouteIds.add(routeId);
      notifyListeners();
      return true;
    }
  }

  void saveRouteIfAbsent(String routeId) {
    if (_savedRouteIds.contains(routeId)) return;
    _savedRouteIds.add(routeId);
    notifyListeners();
  }

  void removeStop(String stopId) {
    if (_savedStopIds.remove(stopId)) {
      notifyListeners();
    }
  }

  void removeRoute(String routeId) {
    if (_savedRouteIds.remove(routeId)) {
      notifyListeners();
    }
  }
}
