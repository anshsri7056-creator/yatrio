import 'package:flutter_test/flutter_test.dart';
import 'package:yatrio/core/constants/dataset_constants.dart';
import 'package:yatrio/features/offline_transit/models/dataset_metadata_model.dart';
import 'package:yatrio/features/offline_transit/models/stop_model.dart';

void main() {
  group('Stop Search & Dataset City Isolation', () {
    test('DatasetMetadataModel distinguishes Delhi demo from Bhopal', () {
      final meta = DatasetMetadataModel.fromMap({
        'dataset_id': 'delhi_demo_v32',
        'city_name': 'Delhi',
        'country': 'India',
        'is_demo': 1,
        'feed_version': 'v32',
        'feed_start_date': '20250101',
        'feed_end_date': '20400101',
        'import_date': '2026-12-23T00:00:00Z',
        'import_status': 'ready',
      });

      expect(meta.cityName, 'Delhi');
      expect(meta.isDemo, isTrue);
      expect(
        meta.cityName.toLowerCase(),
        DatasetConstants.defaultCityId,
      );
    });

    test('GtfsStopModel parses SQLite map', () {
      final stop = GtfsStopModel.fromMap({
        'stop_id': '1',
        'stop_code': '9CE15308',
        'stop_name': 'Rohini Sec 22 Terminal',
        'stop_lat': 28.7179,
        'stop_lon': 77.0639,
      });
      expect(stop.stopName, 'Rohini Sec 22 Terminal');
      expect(stop.stopCode, '9CE15308');
    });
  });
}
