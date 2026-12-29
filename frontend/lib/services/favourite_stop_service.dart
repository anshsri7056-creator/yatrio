import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants/api_constants.dart';
import '../data/sources/connectivity_service.dart';
import '../data/sources/offline_cache_service.dart';
import '../models/favourite_stop_model.dart';
import 'favourite_service.dart';

/// Manages persistent favourite OSM bus stops via `/api/favourites/stops`
/// with SQLite offline storage fallback.
class FavouriteStopService {
  FavouriteStopService({
    http.Client? client,
    OfflineCacheService? cacheService,
    ConnectivityService? connectivityService,
    this.baseUrl = FavouriteService.defaultBackendUrl,
    this.authTokenProvider,
  })  : _client = client ?? http.Client(),
        _cacheService = cacheService ?? OfflineCacheService(),
        _connectivityService = connectivityService ?? ConnectivityService();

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

  Future<List<FavouriteStopModel>> listStops() async {
    final local = await _cacheService.getLocalFavouriteStops();
    final token = await authTokenProvider?.call();
    if (token == null || token.isEmpty || !await _connectivityService.isOnline()) {
      return local;
    }
    try {
      final response = await _client
          .get(
            Uri.parse('$baseUrl/api/favourites/stops'),
            headers: await _headers(),
          )
          .timeout(ApiConstants.connectTimeout);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rawList = decoded['stops'] as List<dynamic>? ?? const [];
        final remote = rawList
            .whereType<Map<String, dynamic>>()
            .map(FavouriteStopModel.fromJson)
            .toList(growable: false);
        await _cacheService.saveLocalFavouriteStops(remote);
        return remote;
      }
    } catch (_) {}
    return local;
  }

  Future<FavouriteStopModel> addStop(FavouriteStopModel draft) async {
    final existing = await _cacheService.getLocalFavouriteStops();
    if (existing.any((s) => s.osmId == draft.osmId && s.osmId != 0)) {
      throw const DuplicateFavouriteException(
        'This bus stop is already in your favourites.',
      );
    }

    final token = await authTokenProvider?.call();
    if (token != null && token.isNotEmpty && await _connectivityService.isOnline()) {
      try {
        final response = await _client
            .post(
              Uri.parse('$baseUrl/api/favourites/stops'),
              headers: await _headers(),
              body: jsonEncode(draft.toJson()),
            )
            .timeout(ApiConstants.connectTimeout);
        if (response.statusCode == 409) {
          throw const DuplicateFavouriteException(
            'This bus stop is already in your favourites.',
          );
        }
        if (response.statusCode == 201 || response.statusCode == 200) {
          final created = FavouriteStopModel.fromJson(
            jsonDecode(response.body) as Map<String, dynamic>,
          );
          await _cacheService.saveLocalFavouriteStops([created, ...existing]);
          return created;
        }
      } on DuplicateFavouriteException {
        rethrow;
      } catch (_) {}
    }

    final localStop = FavouriteStopModel(
      id: draft.id.isEmpty
          ? 'fvs_${DateTime.now().millisecondsSinceEpoch}'
          : draft.id,
      osmId: draft.osmId,
      osmType: draft.osmType,
      stopName: draft.stopName,
      stopCategory: draft.stopCategory,
      latitude: draft.latitude,
      longitude: draft.longitude,
      tags: draft.tags,
      createdAt: DateTime.now(),
    );
    await _cacheService.saveLocalFavouriteStops([localStop, ...existing]);
    return localStop;
  }

  Future<void> deleteStop(String id) async {
    final existing = await _cacheService.getLocalFavouriteStops();
    final token = await authTokenProvider?.call();
    if (token != null && token.isNotEmpty && await _connectivityService.isOnline()) {
      try {
        await _client
            .delete(
              Uri.parse('$baseUrl/api/favourites/stops/$id'),
              headers: await _headers(),
            )
            .timeout(ApiConstants.connectTimeout);
      } catch (_) {}
    }
    final next = existing.where((s) => s.id != id).toList(growable: false);
    await _cacheService.saveLocalFavouriteStops(next);
  }
}
