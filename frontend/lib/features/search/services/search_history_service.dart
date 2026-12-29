import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../offline_transit/models/stop_model.dart';

/// Persists recent GTFS stop selections locally in SharedPreferences.
class SearchHistoryService {
  static const String _prefsKey = 'yatrio_recent_gtfs_stops_v1';
  static const int maxItems = 8;

  Future<List<GtfsStopModel>> loadRecentStops() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_prefsKey) ?? const [];
      return raw
          .map((item) => jsonDecode(item) as Map<String, dynamic>)
          .map(
            (m) => GtfsStopModel(
              stopId: m['stop_id']?.toString() ?? '',
              stopCode: m['stop_code']?.toString() ?? '',
              stopName: m['stop_name']?.toString() ?? '',
              stopLat: (m['stop_lat'] as num?)?.toDouble() ?? 0.0,
              stopLon: (m['stop_lon'] as num?)?.toDouble() ?? 0.0,
            ),
          )
          .where((s) => s.stopId.isNotEmpty && s.stopName.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<List<GtfsStopModel>> addRecentStop(GtfsStopModel stop) async {
    final current = List<GtfsStopModel>.from(await loadRecentStops());
    current.removeWhere((s) => s.stopId == stop.stopId);
    current.insert(0, stop);
    final trimmed = current.take(maxItems).toList(growable: false);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _prefsKey,
        trimmed
            .map(
              (s) => jsonEncode({
                'stop_id': s.stopId,
                'stop_code': s.stopCode,
                'stop_name': s.stopName,
                'stop_lat': s.stopLat,
                'stop_lon': s.stopLon,
              }),
            )
            .toList(growable: false),
      );
    } catch (_) {}
    return trimmed;
  }

  Future<void> clearHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
    } catch (_) {}
  }
}
