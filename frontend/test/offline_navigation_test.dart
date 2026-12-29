import 'package:flutter_test/flutter_test.dart';
import 'package:yatrio/core/database/database_helper.dart';
import 'package:yatrio/features/offline_transit/models/offline_journey_option.dart';
import 'package:yatrio/features/offline_transit/models/stop_model.dart';
import 'package:yatrio/features/offline_transit/models/stop_time_model.dart';
import 'package:yatrio/features/offline_transit/providers/transit_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Offline GTFS Navigation & Database Fallback', () {
    test('handles missing/unavailable SQLite plugin without crashing', () async {
      final provider = TransitProvider(dbHelper: DatabaseHelper());
      await provider.initialize();
      expect(provider.isDatasetReady, isFalse);
      expect(provider.isCitySupportedByGtfs('bhopal'), isFalse);
    });

    test('builds ordered NavigationStop list from GTFS leg', () {
      final provider = TransitProvider(dbHelper: DatabaseHelper());
      const leg = GtfsJourneyLeg(
        routeId: 'r1',
        routeShortName: '102A',
        routeLongName: 'Test',
        tripId: 't1',
        shapeId: 'shp_1',
        boardingStop: GtfsStopModel(
          stopId: '1',
          stopName: 'Stop 1',
          stopLat: 28.71,
          stopLon: 77.06,
        ),
        alightingStop: GtfsStopModel(
          stopId: '2',
          stopName: 'Stop 2',
          stopLat: 28.72,
          stopLon: 77.07,
        ),
        departureSeconds: 21600,
        arrivalSeconds: 22200,
        intermediateStops: [
          GtfsStopTimeModel(
            tripId: 't1',
            arrivalTime: '06:00:00',
            departureTime: '06:00:00',
            arrivalSeconds: 21600,
            departureSeconds: 21600,
            stopId: '1',
            stopSequence: 0,
            stopName: 'Stop 1',
            stopLat: 28.71,
            stopLon: 77.06,
          ),
          GtfsStopTimeModel(
            tripId: 't1',
            arrivalTime: '06:10:00',
            departureTime: '06:10:00',
            arrivalSeconds: 22200,
            departureSeconds: 22200,
            stopId: '2',
            stopSequence: 1,
            stopName: 'Stop 2',
            stopLat: 28.72,
            stopLon: 77.07,
          ),
        ],
      );

      final navStops = provider.buildNavigationStopsForLeg(leg);
      expect(navStops, hasLength(2));
      expect(navStops.first.name, 'Stop 1');
      expect(navStops.last.name, 'Stop 2');
    });
  });
}
