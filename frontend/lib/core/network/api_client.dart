import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import '../errors/osm_exceptions.dart';

/// Shared HTTP client with User-Agent headers, timeouts, rate-limit handling, and bounded retries.
class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Map<String, String> get _defaultHeaders => const {
        'User-Agent': ApiConstants.userAgent,
        'Accept': 'application/json',
      };

  Future<dynamic> getJson(
    Uri uri, {
    Duration timeout = ApiConstants.connectTimeout,
    int maxRetries = ApiConstants.maxRetries,
  }) async {
    return _executeWithRetry(
      () => _client.get(uri, headers: _defaultHeaders).timeout(timeout),
      maxRetries: maxRetries,
    );
  }

  Future<dynamic> postFormJson(
    Uri uri,
    Map<String, String> body, {
    Duration timeout = ApiConstants.overpassTimeout,
    int maxRetries = ApiConstants.maxRetries,
  }) async {
    return _executeWithRetry(
      () => _client
          .post(
            uri,
            headers: {
              ..._defaultHeaders,
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: body,
          )
          .timeout(timeout),
      maxRetries: maxRetries,
    );
  }

  Future<dynamic> _executeWithRetry(
    Future<http.Response> Function() request, {
    required int maxRetries,
  }) async {
    int attempt = 0;
    while (true) {
      try {
        final response = await request();
        if (response.statusCode == 429 || response.statusCode == 503) {
          if (attempt < maxRetries) {
            attempt++;
            await Future<void>.delayed(Duration(milliseconds: 600 * attempt));
            continue;
          }
          throw const OsmRateLimitException();
        }
        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw OsmApiException(
            'Map service returned HTTP ${response.statusCode}.',
            statusCode: response.statusCode,
          );
        }
        return jsonDecode(response.body);
      } on OsmException {
        rethrow;
      } on TimeoutException {
        if (attempt < maxRetries) {
          attempt++;
          continue;
        }
        throw const OsmNetworkException('Request timed out. Please try again.');
      } on FormatException {
        throw const OsmApiException('Received invalid JSON from map service.');
      } catch (_) {
        if (attempt < maxRetries) {
          attempt++;
          await Future<void>.delayed(Duration(milliseconds: 300 * attempt));
          continue;
        }
        throw const OsmNetworkException();
      }
    }
  }

  void dispose() {
    _client.close();
  }
}
