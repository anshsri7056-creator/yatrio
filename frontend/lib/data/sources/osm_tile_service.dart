import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/api_constants.dart';
import 'offline_cache_service.dart';

/// Custom `flutter_map` TileProvider that caches viewed OSM tiles in SQLite
/// for offline viewing while respecting OSM tile usage policies (no bulk prefetching).
class CachedOsmTileProvider extends TileProvider {
  CachedOsmTileProvider({
    required this.cacheService,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  final OfflineCacheService cacheService;
  final http.Client _httpClient;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return _CachedOsmTileImage(
      coordinates: coordinates,
      url: getTileUrl(coordinates, options),
      cacheService: cacheService,
      httpClient: _httpClient,
    );
  }
}

class _CachedOsmTileImage extends ImageProvider<_CachedOsmTileImage> {
  const _CachedOsmTileImage({
    required this.coordinates,
    required this.url,
    required this.cacheService,
    required this.httpClient,
  });

  final TileCoordinates coordinates;
  final String url;
  final OfflineCacheService cacheService;
  final http.Client httpClient;

  @override
  Future<_CachedOsmTileImage> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<_CachedOsmTileImage>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    _CachedOsmTileImage key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(key, decode),
      scale: 1.0,
    );
  }

  Future<ui.Codec> _loadAsync(
    _CachedOsmTileImage key,
    ImageDecoderCallback decode,
  ) async {
    final cached = await cacheService.getCachedTile(
      coordinates.z,
      coordinates.x,
      coordinates.y,
    );
    if (cached != null && cached.isNotEmpty) {
      final buffer = await ui.ImmutableBuffer.fromUint8List(cached);
      return decode(buffer);
    }

    final response = await httpClient
        .get(
          Uri.parse(url),
          headers: const {'User-Agent': ApiConstants.userAgent},
        )
        .timeout(ApiConstants.connectTimeout);

    if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
      throw Exception('Failed to load OSM tile ${coordinates.z}/${coordinates.x}/${coordinates.y}');
    }

    final bytes = response.bodyBytes;
    await cacheService.saveTile(coordinates.z, coordinates.x, coordinates.y, bytes);
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    return decode(buffer);
  }

  @override
  bool operator ==(Object other) {
    return other is _CachedOsmTileImage &&
        other.coordinates == coordinates &&
        other.url == url;
  }

  @override
  int get hashCode => Object.hash(coordinates, url);
}
