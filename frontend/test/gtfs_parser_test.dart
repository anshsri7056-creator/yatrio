import 'package:flutter_test/flutter_test.dart';
import 'package:yatrio/core/utils/distance_calculator.dart';

void main() {
  group('GTFS Time & Coordinate Utilities', () {
    test('parses and formats extended GTFS times >= 24:00:00', () {
      final sec = DistanceCalculator.parseGtfsTimeSeconds('25:15:00');
      expect(sec, 25 * 3600 + 15 * 60);
      expect(DistanceCalculator.formatGtfsTime(sec!), '01:15 (+1d)');
      expect(DistanceCalculator.formatGtfsTime(6 * 3600 + 5 * 60), '06:05');
    });

    test('computes Haversine distance accurately', () {
      final d = DistanceCalculator.metersBetween(28.7179, 77.0639, 28.7135, 77.0603);
      expect(d, inInclusiveRange(550, 680));
    });
  });
}
