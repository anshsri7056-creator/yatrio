import 'package:flutter_test/flutter_test.dart';
import 'package:yatrio/core/constants/dataset_constants.dart';
import 'package:yatrio/core/database/database_constants.dart';
import 'package:yatrio/features/offline_transit/services/gtfs_importer_service.dart';

void main() {
  group('GtfsImporterService utilities & Delhi dataset config', () {
    test('parseGtfsTimeToSeconds handles extended >= 24:00:00 times', () {
      expect(GtfsImporterService.parseGtfsTimeToSeconds('06:05:00'), 21900);
      expect(GtfsImporterService.parseGtfsTimeToSeconds('24:15:30'), 87330);
      expect(GtfsImporterService.parseGtfsTimeToSeconds('25:00:00'), 90000);
    });

    test('parseCsvLine handles quoted fields with commas', () {
      final cols = GtfsImporterService.parseCsvLine(
        '101,"Kashmere Gate, ISBT",28.6675,77.2282',
      );
      expect(cols, ['101', 'Kashmere Gate, ISBT', '28.6675', '77.2282']);
    });

    test('DatasetConstants and DatabaseConstants point to Delhi GTFS v32', () {
      expect(DatasetConstants.defaultCityId, 'delhi');
      expect(DatasetConstants.defaultCityName, 'Delhi');
      expect(DatabaseConstants.expectedFeedVersion, 'v32');
      expect(DatabaseConstants.tableFavouriteRoutes, 'favourite_routes');
    });
  });
}
