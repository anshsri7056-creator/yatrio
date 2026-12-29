import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

/// Foreground GPS permission states handled by Yatrio.
enum YatrioLocationPermissionStatus {
  granted,
  serviceDisabled,
  denied,
  deniedForever,
  unavailable,
}

/// Manages runtime foreground location permissions without falling back to dummy coordinates.
class LocationPermissionHelper {
  const LocationPermissionHelper();

  Future<YatrioLocationPermissionStatus> ensureForegroundPermission() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return YatrioLocationPermissionStatus.serviceDisabled;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      return switch (permission) {
        LocationPermission.always ||
        LocationPermission.whileInUse =>
          YatrioLocationPermissionStatus.granted,
        LocationPermission.denied => YatrioLocationPermissionStatus.denied,
        LocationPermission.deniedForever =>
          YatrioLocationPermissionStatus.deniedForever,
        LocationPermission.unableToDetermine =>
          YatrioLocationPermissionStatus.unavailable,
      };
    } on MissingPluginException {
      return YatrioLocationPermissionStatus.unavailable;
    } catch (_) {
      return YatrioLocationPermissionStatus.unavailable;
    }
  }

  Future<bool> openAppSettings() async {
    try {
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }
}
