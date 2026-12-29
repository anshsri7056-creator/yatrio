import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yatrio/core/database/database_helper.dart';
import 'package:yatrio/features/offline_transit/models/offline_journey_option.dart';
import 'package:yatrio/features/offline_transit/models/stop_model.dart';
import 'package:yatrio/features/offline_transit/models/stop_time_model.dart';
import 'package:yatrio/features/offline_transit/services/offline_route_service.dart';
import 'package:yatrio/features/offline_transit/widgets/bus_route_card.dart';
import 'package:yatrio/features/search/providers/search_provider.dart';

void main() {
  const stopA = GtfsStopModel(
    stopId: '1',
    stopName: 'Rohini Sec 22 Terminal',
    stopLat: 28.717971,
    stopLon: 77.063900,
  );
  const stopB = GtfsStopModel(
    stopId: '2',
    stopName: 'Kashmere Gate ISBT',
    stopLat: 28.6675,
    stopLon: 77.2282,
  );

  group('SearchProvider & OfflineRouteService sorting', () {
    test('retains stop_id across selection, swap, and same-stop guard',
        () async {
      final provider = SearchProvider(dbHelper: DatabaseHelper());
      await provider.selectStop(stopA, target: SearchFieldTarget.from);
      await provider.selectStop(stopB, target: SearchFieldTarget.to);

      expect(provider.fromStop?.stopId, '1');
      expect(provider.toStop?.stopId, '2');

      provider.swapStops();
      expect(provider.fromStop?.stopId, '2');
      expect(provider.toStop?.stopId, '1');

      await provider.selectStop(stopA, target: SearchFieldTarget.from);
      final results = await provider.findJourneys();
      expect(results, isEmpty);
      expect(
        provider.validationError,
        contains('Origin and destination stops are the same'),
      );
      provider.dispose();
    });

    test('sortJourneyOptions prefers fewer transfers then earlier arrival', () {
      const directLate = OfflineJourneyOption(
        legs: [
          GtfsJourneyLeg(
            routeId: 'r1',
            routeShortName: '102A',
            routeLongName: 'Route 102A',
            tripId: 't1',
            shapeId: 's1',
            boardingStop: stopA,
            alightingStop: stopB,
            departureSeconds: 30000,
            arrivalSeconds: 33000,
          ),
        ],
      );
      const directEarly = OfflineJourneyOption(
        legs: [
          GtfsJourneyLeg(
            routeId: 'r2',
            routeShortName: '764',
            routeLongName: 'Route 764',
            tripId: 't2',
            shapeId: 's2',
            boardingStop: stopA,
            alightingStop: stopB,
            departureSeconds: 29000,
            arrivalSeconds: 31500,
          ),
        ],
      );
      const oneTransferEarlier = OfflineJourneyOption(
        legs: [
          GtfsJourneyLeg(
            routeId: 'r3',
            routeShortName: '114',
            routeLongName: 'Leg 1',
            tripId: 't3',
            shapeId: 's3',
            boardingStop: stopA,
            alightingStop: stopA,
            departureSeconds: 28000,
            arrivalSeconds: 29000,
          ),
          GtfsJourneyLeg(
            routeId: 'r4',
            routeShortName: '901',
            routeLongName: 'Leg 2',
            tripId: 't4',
            shapeId: 's4',
            boardingStop: stopA,
            alightingStop: stopB,
            departureSeconds: 29500,
            arrivalSeconds: 31000,
          ),
        ],
      );

      final sorted = OfflineRouteService.sortJourneyOptions([
        oneTransferEarlier,
        directLate,
        directEarly,
      ]);
      expect(sorted.map((o) => o.legs.first.routeShortName).toList(), [
        '764',
        '102A',
        '114',
      ]);
    });

    testWidgets('OfflineBusRouteCard displays operator, View Stops, Start Navigation',
        (tester) async {
      var viewStopsTapped = false;
      var navTapped = false;
      const option = OfflineJourneyOption(
        legs: [
          GtfsJourneyLeg(
            routeId: 'r1',
            routeShortName: '102A',
            routeLongName: 'Rohini to Kashmere Gate',
            agencyName: 'DIMTS',
            tripId: 't1',
            shapeId: 's1',
            boardingStop: stopA,
            alightingStop: stopB,
            departureSeconds: 87000, // 24:10:00 (>24:00:00)
            arrivalSeconds: 90000, // 25:00:00
            intermediateStops: [
              GtfsStopTimeModel(
                tripId: 't1',
                arrivalTime: '24:10:00',
                departureTime: '24:10:00',
                arrivalSeconds: 87000,
                departureSeconds: 87000,
                stopId: '1',
                stopSequence: 1,
              ),
              GtfsStopTimeModel(
                tripId: 't1',
                arrivalTime: '25:00:00',
                departureTime: '25:00:00',
                arrivalSeconds: 90000,
                departureSeconds: 90000,
                stopId: '2',
                stopSequence: 2,
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OfflineBusRouteCard(
              option: option,
              onViewStops: () => viewStopsTapped = true,
              onTap: () => navTapped = true,
            ),
          ),
        ),
      );

      expect(find.text('102A'), findsOneWidget);
      expect(find.text('DIMTS'), findsOneWidget);
      expect(find.text('Direct'), findsOneWidget);

      await tester.tap(find.text('View Stops'));
      expect(viewStopsTapped, isTrue);

      await tester.tap(find.text('Start Navigation'));
      expect(navTapped, isTrue);
    });
  });
}
