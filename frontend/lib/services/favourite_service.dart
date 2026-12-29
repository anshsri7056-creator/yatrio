import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants/api_constants.dart';
import '../core/errors/osm_exceptions.dart';
import '../data/sources/connectivity_service.dart';
import '../data/sources/offline_cache_service.dart';
import '../models/favourite_route_model.dart';

class DuplicateFavouriteException implements Exception {
  const DuplicateFavouriteException([
    this.message = 'This route is already in your favourites.',
  ]);
  final String message;

  @override
  String toString() => message;
}

/// Manages persistent favourite routes via the Go backend (`/api/favourites`)
/// with SQLite offline storage fallback.
class FavouriteService {
  FavouriteService({
    http.Client? client,
    OfflineCacheService? cacheService,
    ConnectivityService? connectivityService,
    this.baseUrl = defaultBackendUrl,
    this.authTokenProvider,
  })  : _client = client ?? http.Client(),
        _cacheService = cacheService ?? OfflineCacheService(),
        _connectivityService = connectivityService ?? ConnectivityService();

  static const String defaultBackendUrl = ApiConstants.backendBaseUrl;

  final http.Client _client;
  final OfflineCacheService _cacheService;
  final ConnectivityService _connectivityService;
  final String baseUrl;
  final Future<String?> Function()? authTokenProvider;

  Future<Map<String, String>> _headers() async {
    final token = await authTokenProvider?.call();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<List<FavouriteRouteModel>> listRoutes() async {
    final local = await _cacheService.getLocalFavouriteRoutes();
    final token = await authTokenProvider?.call();
    if (token == null || token.isEmpty || !await _connectivityService.isOnline()) {
      return local;
    }

    try {
      final response = await _client
          .get(Uri.parse('$baseUrl/api/favourites'), headers: await _headers())
          .timeout(ApiConstants.connectTimeout);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rawList = decoded['routes'] as List<dynamic>? ?? const [];
        final remote = rawList
            .whereType<Map<String, dynamic>>()
            .map(FavouriteRouteModel.fromJson)
            .toList(growable: false);
        await _cacheService.saveLocalFavouriteRoutes(remote);
        return remote;
      }
    } catch (_) {
      // Fall back to locally cached routes when backend is unreachable.
    }
    return local;
  }

  Future<FavouriteRouteModel> addRoute(FavouriteRouteModel draft) async {
    final existing = await _cacheService.getLocalFavouriteRoutes();
    if (_hasDuplicate(existing, draft)) {
      throw const DuplicateFavouriteException();
    }

    final token = await authTokenProvider?.call();
    if (token != null && token.isNotEmpty && await _connectivityService.isOnline()) {
      try {
        final response = await _client
            .post(
              Uri.parse('$baseUrl/api/favourites'),
              headers: await _headers(),
              body: jsonEncode(draft.toJson()),
            )
            .timeout(ApiConstants.connectTimeout);
        if (response.statusCode == 409) {
          throw const DuplicateFavouriteException();
        }
        if (response.statusCode == 201 || response.statusCode == 200) {
          final created = FavouriteRouteModel.fromJson(
            jsonDecode(response.body) as Map<String, dynamic>,
          );
          await _cacheService.saveLocalFavouriteRoutes([created, ...existing]);
          return created;
        }
      } on DuplicateFavouriteException {
        rethrow;
      } catch (_) {
        // Save locally with pendingSync if backend is offline.
      }
    }

    final localRoute = draft.copyWith(
      id: draft.id.isEmpty
          ? 'fav_${DateTime.now().millisecondsSinceEpoch}'
          : draft.id,
      pendingSync: true,
      updatedAt: DateTime.now(),
    );
    await _cacheService.saveLocalFavouriteRoutes([localRoute, ...existing]);
    return localRoute;
  }

  Future<FavouriteRouteModel> updateRoute(
    String id, {
    String? routeName,
    Map<String, dynamic>? preferences,
  }) async {
    final existing = await _cacheService.getLocalFavouriteRoutes();
    final idx = existing.indexWhere((r) => r.id == id);
    if (idx == -1) {
      throw const OsmApiException('Favourite route not found.');
    }

    final token = await authTokenProvider?.call();
    if (token != null && token.isNotEmpty && await _connectivityService.isOnline()) {
      try {
        final response = await _client
            .put(
              Uri.parse('$baseUrl/api/favourites/$id'),
              headers: await _headers(),
              body: jsonEncode({
                'routeName': ?routeName,
                'preferences': ?preferences,
              }),
            )
            .timeout(ApiConstants.connectTimeout);
        if (response.statusCode == 200) {
          final updated = FavouriteRouteModel.fromJson(
            jsonDecode(response.body) as Map<String, dynamic>,
          );
          final next = List<FavouriteRouteModel>.from(existing);
          next[idx] = updated;
          await _cacheService.saveLocalFavouriteRoutes(next);
          return updated;
        }
      } catch (_) {}
    }

    final updated = existing[idx].copyWith(
      routeName: routeName ?? existing[idx].routeName,
      preferences: preferences ?? existing[idx].preferences,
      updatedAt: DateTime.now(),
      pendingSync: true,
    );
    final next = List<FavouriteRouteModel>.from(existing);
    next[idx] = updated;
    await _cacheService.saveLocalFavouriteRoutes(next);
    return updated;
  }

  Future<void> deleteRoute(String id) async {
    final existing = await _cacheService.getLocalFavouriteRoutes();
    final token = await authTokenProvider?.call();
    if (token != null && token.isNotEmpty && await _connectivityService.isOnline()) {
      try {
        await _client
            .delete(
              Uri.parse('$baseUrl/api/favourites/$id'),
              headers: await _headers(),
            )
            .timeout(ApiConstants.connectTimeout);
      } catch (_) {}
    }
    final next = existing.where((r) => r.id != id).toList(growable: false);
    await _cacheService.saveLocalFavouriteRoutes(next);
  }

  bool _hasDuplicate(
    List<FavouriteRouteModel> existing,
    FavouriteRouteModel candidate,
  ) {
    return existing.any(
      (r) =>
          (r.originLatitude - candidate.originLatitude).abs() < 0.0005 &&
          (r.originLongitude - candidate.originLongitude).abs() < 0.0005 &&
          (r.destinationLatitude - candidate.destinationLatitude).abs() < 0.0005 &&
          (r.destinationLongitude - candidate.destinationLongitude).abs() < 0.0005,
    );
  }
}
