import 'package:test/test.dart';
import '../gtfs/importer/gtfs_csv_parser.dart';
import '../gtfs/importer/gtfs_validator.dart';

void main() {
  test('parses quoted CSV fields and extended GTFS times >= 24:00:00', () {
    final row = GtfsCsvParser.parseLine('101,"Rohini, Sec 22",28.71,77.06');
    expect(row, ['101', 'Rohini, Sec 22', '28.71', '77.06']);

    expect(GtfsCsvParser.parseGtfsTimeSeconds('06:05:00'), 21900);
    expect(GtfsCsvParser.parseGtfsTimeSeconds('25:15:30'), 90930);
    expect(GtfsCsvParser.parseGtfsTimeSeconds('invalid'), isNull);
  });

  test('validates coordinates accurately', () {
    expect(GtfsValidator.isValidCoordinates(28.71, 77.06), isTrue);
    expect(GtfsValidator.isValidCoordinates(0.0, 0.0), isFalse);
    expect(GtfsValidator.isValidCoordinates(95.0, 77.06), isFalse);
  });
}
