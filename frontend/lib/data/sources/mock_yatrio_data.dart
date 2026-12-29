import 'dart:ui';

import '../models/bus_route.dart';
import '../models/bus_stop.dart';
import '../models/city.dart';

/// Fallback Delhi transit fixtures used when SQLite GTFS is unavailable in tests.
abstract final class MockYatrioData {
  static const List<City> cities = [
    City(
      id: 'delhi',
      name: 'Delhi',
      state: 'Delhi NCR (GTFS)',
      isAvailable: true,
    ),
  ];

  static const List<BusStop> stops = [
    BusStop(
      id: 'kashmere_gate',
      name: 'Kashmere Gate',
      area: 'ISBT Kashmere Gate Terminal, North Delhi',
      mapPoint: Offset(0.56, 0.24),
      distanceFromUserKm: 1.3,
      isLandmark: true,
    ),
    BusStop(
      id: 'rohini_sec_22',
      name: 'Rohini Sec 22',
      area: 'Rohini Sector 22 Terminal, North West Delhi',
      mapPoint: Offset(0.24, 0.22),
      distanceFromUserKm: 0.4,
    ),
    BusStop(
      id: 'azadpur',
      name: 'Azadpur Terminal',
      area: 'GT Karnal Road, North Delhi',
      mapPoint: Offset(0.46, 0.36),
      distanceFromUserKm: 1.1,
    ),
    BusStop(
      id: 'connaught_place',
      name: 'Connaught Place',
      area: 'Rajiv Chowk, Central Delhi',
      mapPoint: Offset(0.50, 0.50),
      distanceFromUserKm: 0.9,
      isLandmark: true,
    ),
    BusStop(
      id: 'new_delhi_station',
      name: 'New Delhi Railway Station',
      area: 'Ajmeri Gate Plaza, Central Delhi',
      mapPoint: Offset(0.52, 0.44),
      distanceFromUserKm: 1.0,
      isLandmark: true,
    ),
    BusStop(
      id: 'anand_vihar',
      name: 'Anand Vihar ISBT',
      area: 'East Delhi Transit Hub',
      mapPoint: Offset(0.80, 0.34),
      distanceFromUserKm: 1.8,
      isLandmark: true,
    ),
    BusStop(
      id: 'india_gate',
      name: 'India Gate',
      area: 'Kartavya Path, New Delhi',
      mapPoint: Offset(0.56, 0.56),
      distanceFromUserKm: 2.3,
      isLandmark: true,
    ),
    BusStop(
      id: 'dwarka',
      name: 'Dwarka Sec 21',
      area: 'South West Delhi',
      mapPoint: Offset(0.22, 0.72),
      distanceFromUserKm: 4.5,
    ),
  ];

  static const List<BusRoute> routes = [
    BusRoute(
      id: 'route_102a',
      busNumber: '102A',
      durationMinutes: 32,
      boardingStopId: 'rohini_sec_22',
      boardingStopName: 'Rohini Sec 22',
      destinationStopId: 'kashmere_gate',
      destinationStopName: 'Kashmere Gate',
      stopCount: 12,
      walkingDistanceKm: 0.4,
      keyStopNames: [
        'Rohini Sec 22',
        'Azadpur Terminal',
        'Civil Lines',
        'Kashmere Gate',
      ],
      allStopNames: [
        'Rohini Sec 22',
        'Lakhhi Ram Park',
        'Azadpur Terminal',
        'Model Town',
        'Civil Lines',
        'Kashmere Gate',
      ],
      polylinePoints: [
        Offset(0.24, 0.22),
        Offset(0.46, 0.36),
        Offset(0.56, 0.24),
      ],
      sampleDepartures: ['06:05', '06:20', '06:35', '06:50'],
      frequencyText: 'Every 15 min',
      operatingHours: '05:30 - 22:30',
    ),
    BusRoute(
      id: 'route_764',
      busNumber: '764',
      durationMinutes: 35,
      boardingStopId: 'anand_vihar',
      boardingStopName: 'Anand Vihar ISBT',
      destinationStopId: 'kashmere_gate',
      destinationStopName: 'Kashmere Gate',
      stopCount: 14,
      walkingDistanceKm: 0.6,
      keyStopNames: [
        'Anand Vihar ISBT',
        'ITO',
        'Delhi Gate',
        'Kashmere Gate',
      ],
      allStopNames: [
        'Anand Vihar ISBT',
        'Preet Vihar',
        'ITO',
        'Delhi Gate',
        'Kashmere Gate',
      ],
      polylinePoints: [
        Offset(0.80, 0.34),
        Offset(0.64, 0.46),
        Offset(0.56, 0.24),
      ],
      sampleDepartures: ['06:10', '06:30', '06:50', '07:10'],
      frequencyText: 'Every 20 min',
      operatingHours: '06:00 - 22:00',
    ),
  ];

  static const List<String> defaultFavouriteStopIds = [
    'kashmere_gate',
    'rohini_sec_22',
    'connaught_place',
    'anand_vihar',
  ];

  static const List<String> defaultFavouriteRouteIds = [
    'route_102a',
  ];
}
