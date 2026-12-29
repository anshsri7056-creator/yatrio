import 'package:flutter_test/flutter_test.dart';
import 'package:yatrio/features/offline_transit/models/offline_journey_option.dart';
import 'package:yatrio/features/offline_transit/models/stop_model.dart';
import 'package:yatrio/features/offline_transit/models/stop_time_model.dart';

void main() {
  group('OfflineJourneyOption & Route Sequence', () {
    test('computes direct and transfer duration and bus summary', () {
      const stopA = GtfsStopModel(
        stopId: '1',
        stopName: 'Rohini Sec 22',
        stopLat: 28.7179,
        stopLon: 77.0639,
      );
      const stopB = GtfsStopModel(
        stopId: '2',
        stopName: 'Azadpur Terminal',
        stopLat: 28.7070,
        stopLon: 77.1800,
      );
      final opt = OfflineJourneyOption(
        walkingMeters: 120,
        legs: const [
          GtfsJourneyLeg(
            routeId: 'r1',
            routeShortName: '102A',
            routeLongName: 'Rohini to Azadpur',
            tripId: 't1',
            shapeId: 'shp_1',
            boardingStop: stopA,
            alightingStop: stopB,
            departureSeconds: 21600,
            arrivalSeconds: 23400,
            intermediateStops: [
              GtfsStopTimeModel(
                tripId: 't1',
                arrivalTime: '06:00:00',
                departureTime: '06:00:00',
                arrivalSeconds: 21600,
                departureSeconds: 21600,
                stopId: '1',
                stopSequence: 0,
                stopName: 'Rohini Sec 22',
              ),
              GtfsStopTimeModel(
                tripId: 't1',
                arrivalTime: '06:30:00',
                departureTime: '06:30:00',
                arrivalSeconds: 23400,
                departureSeconds: 23400,
                stopId: '2',
                stopSequence: 1,
                stopName: 'Azadpur Terminal',
              ),
            ],
          ),
        ],
      );

      expect(opt.isDirect, isTrue);
      expect(opt.totalDurationMinutes, 30);
      expect(opt.summaryBusNumbers, '102A');
      expect(opt.legs.first.intermediateStops, hasLength(2));
    });
  });
}
