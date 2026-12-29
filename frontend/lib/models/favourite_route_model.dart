import 'package:latlong2/latlong.dart';

class FavouriteRouteStopModel {
  const FavouriteRouteStopModel({
    this.id = '',
    required this.stopName,
    required this.latitude,
    required this.longitude,
    required this.stopOrder,
    this.osmId = 0,
  });

  final String id;
  final String stopName;
  final double latitude;
  final double longitude;
  final int stopOrder;
  final int osmId;

  LatLng get latLng => LatLng(latitude, longitude);

  Map<String, dynamic> toJson() => {
        if (id.isNotEmpty) 'id': id,
        'stopName': stopName,
        'latitude': latitude,
        'longitude': longitude,
        'stopOrder': stopOrder,
        'osmId': osmId,
      };

  factory FavouriteRouteStopModel.fromJson(Map<String, dynamic> json) {
    return FavouriteRouteStopModel(
      id: json['id']?.toString() ?? '',
      stopName: json['stopName']?.toString() ?? 'Stop',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      stopOrder: (json['stopOrder'] as num?)?.toInt() ?? 0,
      osmId: (json['osmId'] as num?)?.toInt() ?? 0,
    );
  }
}

class FavouriteRouteModel {
  const FavouriteRouteModel({
    required this.id,
    this.userId = 'local_user',
    required this.routeName,
    required this.originName,
    required this.originLatitude,
    required this.originLongitude,
    required this.destinationName,
    required this.destinationLatitude,
    required this.destinationLongitude,
    this.routeId,
    this.distanceMeters = 0,
    this.estimatedDurationSeconds = 0,
    this.preferences = const {},
    this.stops = const [],
    this.createdAt,
    this.updatedAt,
    this.pendingSync = false,
  });

  final String id;
  final String userId;
  final String routeName;
  final String originName;
  final double originLatitude;
  final double originLongitude;
  final String destinationName;
  final double destinationLatitude;
  final double destinationLongitude;
  final String? routeId;
  final double distanceMeters;
  final double estimatedDurationSeconds;
  final Map<String, dynamic> preferences;
  final List<FavouriteRouteStopModel> stops;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool pendingSync;

  LatLng get origin => LatLng(originLatitude, originLongitude);
  LatLng get destination => LatLng(destinationLatitude, destinationLongitude);
  double get distanceKm => distanceMeters / 1000.0;
  int get estimatedMinutes =>
      estimatedDurationSeconds > 0 ? (estimatedDurationSeconds / 60).ceil() : 0;

  FavouriteRouteModel copyWith({
    String? id,
    String? routeName,
    Map<String, dynamic>? preferences,
    bool? pendingSync,
    DateTime? updatedAt,
  }) {
    return FavouriteRouteModel(
      id: id ?? this.id,
      userId: userId,
      routeName: routeName ?? this.routeName,
      originName: originName,
      originLatitude: originLatitude,
      originLongitude: originLongitude,
      destinationName: destinationName,
      destinationLatitude: destinationLatitude,
      destinationLongitude: destinationLongitude,
      routeId: routeId,
      distanceMeters: distanceMeters,
      estimatedDurationSeconds: estimatedDurationSeconds,
      preferences: preferences ?? this.preferences,
      stops: stops,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      pendingSync: pendingSync ?? this.pendingSync,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'routeName': routeName,
        'originName': originName,
        'originLatitude': originLatitude,
        'originLongitude': originLongitude,
        'destinationName': destinationName,
        'destinationLatitude': destinationLatitude,
        'destinationLongitude': destinationLongitude,
        if (routeId != null) 'routeId': routeId,
        'distanceMeters': distanceMeters,
        'estimatedDurationSeconds': estimatedDurationSeconds,
        'preferences': preferences,
        'stops': stops.map((s) => s.toJson()).toList(growable: false),
        if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
        if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
        'pendingSync': pendingSync,
      };

  factory FavouriteRouteModel.fromJson(Map<String, dynamic> json) {
    final rawStops = json['stops'] as List<dynamic>? ?? const [];
    final rawPrefs = json['preferences'];
    return FavouriteRouteModel(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? 'local_user',
      routeName: json['routeName']?.toString() ?? '',
      originName: json['originName']?.toString() ?? '',
      originLatitude: (json['originLatitude'] as num?)?.toDouble() ?? 0.0,
      originLongitude: (json['originLongitude'] as num?)?.toDouble() ?? 0.0,
      destinationName: json['destinationName']?.toString() ?? '',
      destinationLatitude:
          (json['destinationLatitude'] as num?)?.toDouble() ?? 0.0,
      destinationLongitude:
          (json['destinationLongitude'] as num?)?.toDouble() ?? 0.0,
      routeId: json['routeId']?.toString(),
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble() ?? 0.0,
      estimatedDurationSeconds:
          (json['estimatedDurationSeconds'] as num?)?.toDouble() ?? 0.0,
      preferences: rawPrefs is Map
          ? Map<String, dynamic>.from(rawPrefs)
          : const {},
      stops: rawStops
          .whereType<Map<String, dynamic>>()
          .map(FavouriteRouteStopModel.fromJson)
          .toList(growable: false),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
      pendingSync: json['pendingSync'] == true,
    );
  }
}
