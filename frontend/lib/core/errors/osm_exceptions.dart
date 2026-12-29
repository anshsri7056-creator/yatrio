/// Base exception for OpenStreetMap and location service failures.
sealed class OsmException implements Exception {
  const OsmException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Thrown when the device is offline or a network socket/timeout error occurs.
class OsmNetworkException extends OsmException {
  const OsmNetworkException([
    super.message = 'Unable to reach map services. Check your internet connection.',
  ]);
}

/// Thrown when an API returns HTTP 429 (Too Many Requests) or 503 rate-limiting.
class OsmRateLimitException extends OsmException {
  const OsmRateLimitException([
    super.message = 'Map service is busy. Please wait a moment and try again.',
  ]);
}

/// Thrown when an API returns an unexpected HTTP status or malformed JSON payload.
class OsmApiException extends OsmException {
  const OsmApiException(super.message, {this.statusCode});

  final int? statusCode;
}

/// Thrown when GPS hardware or location permissions prevent reading user coordinates.
class LocationAccessException extends OsmException {
  const LocationAccessException(super.message, {this.isPermanent = false});

  final bool isPermanent;
}
