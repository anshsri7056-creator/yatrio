import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants/api_constants.dart';
import '../models/navigation_model.dart';

/// Syncs active navigation sessions (live or demo) with the Go backend when
/// authenticated. Fails silently offline so local GTFS navigation never blocks.
class BackendNavigationService {
  BackendNavigationService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  Future<String?> startSession({
    required String? bearerToken,
    required String originName,
    required double originLat,
    required double originLon,
    required String destinationName,
    required double destinationLat,
    required double destinationLon,
    required NavigationMode mode,
    required List<NavigationStop> stops,
  }) async {
    if (bearerToken == null || bearerToken.isEmpty) return null;
    try {
      final uri = Uri.parse('${ApiConstants.backendBaseUrl}/api/v1/navigation/sessions');
      final res = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $bearerToken',
            },
            body: jsonEncode({
              'originName': originName,
              'originLatitude': originLat,
              'originLongitude': originLon,
              'destinationName': destinationName,
              'destinationLatitude': destinationLat,
              'destinationLongitude': destinationLon,
              'mode': mode.name,
              'orderedStops': stops
                  .map((s) => {
                        'stopName': s.name,
                        'latitude': s.latitude,
                        'longitude': s.longitude,
                        'stopOrder': s.order,
                        'osmId': s.osmId,
                      })
                  .toList(),
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return data['id'] as String?;
      }
    } catch (_) {}
    return null;
  }

  Future<void> updateSession({
    required String? bearerToken,
    required String? sessionId,
    int? currentStopIndex,
    NavigationMode? mode,
    String? status,
  }) async {
    if (bearerToken == null ||
        bearerToken.isEmpty ||
        sessionId == null ||
        sessionId.isEmpty) {
      return;
    }
    try {
      final uri = Uri.parse(
        '${ApiConstants.backendBaseUrl}/api/v1/navigation/sessions/$sessionId',
      );
      final body = <String, dynamic>{};
      if (currentStopIndex != null) body['currentStopIndex'] = currentStopIndex;
      if (mode != null) body['mode'] = mode.name;
      if (status != null) body['status'] = status;

      await _client
          .patch(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $bearerToken',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }
}
