import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../core/errors/osm_exceptions.dart';
import '../../core/location/location_permission.dart';

/// Device GPS location service. Never substitutes a hardcoded fallback coordinate.
class GpsLocationService {
  const GpsLocationService({
    this.permissionHelper = const LocationPermissionHelper(),
  });

  final LocationPermissionHelper permissionHelper;

  Future<LatLng> getCurrentPosition() async {
    final status = await permissionHelper.ensureForegroundPermission();
    switch (status) {
      case YatrioLocationPermissionStatus.serviceDisabled:
        throw const LocationAccessException(
          'Location services (GPS) are turned off. Please enable GPS to detect your location.',
        );
      case YatrioLocationPermissionStatus.denied:
        throw const LocationAccessException(
          'Location permission was denied. Allow location access to center on your position.',
        );
      case YatrioLocationPermissionStatus.deniedForever:
        throw const LocationAccessException(
          'Location permission is permanently denied. Enable it in Android App Settings.',
          isPermanent: true,
        );
      case YatrioLocationPermissionStatus.unavailable:
        throw const LocationAccessException(
          'GPS hardware is unavailable on this device.',
        );
      case YatrioLocationPermissionStatus.granted:
        break;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return LatLng(position.latitude, position.longitude);
    } on MissingPluginException {
      throw const LocationAccessException('GPS plugin is unavailable.');
    } catch (_) {
      throw const LocationAccessException(
        'Could not obtain a GPS fix. Ensure you have a clear view of the sky.',
      );
    }
  }

  Stream<LatLng> watchPosition({int distanceFilterMeters = 10}) {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilterMeters,
      ),
    ).map((pos) => LatLng(pos.latitude, pos.longitude));
  }

  /// Streams raw GPS coordinates paired with horizontal accuracy (meters).
  Stream<({LatLng position, double accuracyMeters})> watchPositionWithAccuracy({
    int distanceFilterMeters = 5,
  }) {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: distanceFilterMeters,
      ),
    ).map(
      (pos) => (
        position: LatLng(pos.latitude, pos.longitude),
        accuracyMeters: pos.accuracy,
      ),
    );
  }
}
