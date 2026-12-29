import 'package:flutter_test/flutter_test.dart';
import 'package:yatrio/core/utils/distance_calculator.dart';
import 'package:yatrio/features/offline_transit/models/service_calendar_model.dart';

void main() {
  group('GTFS Schedule & Service Calendar', () {
    test('checks operating weekdays and extended duration', () {
      final cal = GtfsServiceCalendarModel.fromMap({
        'service_id': '1',
        'monday': 1,
        'tuesday': 1,
        'wednesday': 1,
        'thursday': 1,
        'friday': 1,
        'saturday': 0,
        'sunday': 0,
        'start_date': '20250101',
        'end_date': '20400101',
      });

      expect(cal.runsOnWeekday(DateTime.monday), isTrue);
      expect(cal.runsOnWeekday(DateTime.saturday), isFalse);
      expect(DistanceCalculator.durationMinutes(85800, 87600), 30);
    });
  });
}
