import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Pure-Dart network reachability monitor (avoids native AGP version conflicts).
class ConnectivityService {
  ConnectivityService();

  Future<bool> isOnline() async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) {
      return true;
    }
    try {
      final result = await InternetAddress.lookup('tile.openstreetmap.org')
          .timeout(const Duration(seconds: 2));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Stream<bool> get onConnectivityChanged => const Stream<bool>.empty();
}
