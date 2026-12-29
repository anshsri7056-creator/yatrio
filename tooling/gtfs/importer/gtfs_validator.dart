import 'gtfs_csv_parser.dart';

class ImportReport {
  int agenciesImported = 0;
  int routesImported = 0;
  int stopsImported = 0;
  int calendarImported = 0;
  int calendarDatesImported = 0;
  int tripsImported = 0;
  int stopTimesImported = 0;
  int shapesImported = 0;

  int invalidRows = 0;
  int duplicateRows = 0;
  int foreignKeyErrors = 0;
  final List<String> warnings = <String>[];

  void addWarning(String msg) {
    if (warnings.length < 50) {
      warnings.add(msg);
    }
  }

  Map<String, dynamic> toJson() => {
        'agenciesImported': agenciesImported,
        'routesImported': routesImported,
        'stopsImported': stopsImported,
        'calendarImported': calendarImported,
        'calendarDatesImported': calendarDatesImported,
        'tripsImported': tripsImported,
        'stopTimesImported': stopTimesImported,
        'shapesImported': shapesImported,
        'invalidRows': invalidRows,
        'duplicateRows': duplicateRows,
        'foreignKeyErrors': foreignKeyErrors,
        'warnings': warnings,
      };
}

class GtfsValidator {
  static bool isValidCoordinates(double? lat, double? lon) {
    if (lat == null || lon == null) return false;
    if (lat == 0.0 && lon == 0.0) return false;
    return lat >= -90.0 && lat <= 90.0 && lon >= -180.0 && lon <= 180.0;
  }

  static bool hasRequiredHeaders(
    Map<String, int> header,
    List<String> requiredCols,
    String fileName,
    ImportReport report,
  ) {
    for (final col in requiredCols) {
      if (!header.containsKey(col)) {
        report.addWarning('$fileName missing required header "$col"');
        return false;
      }
    }
    return true;
  }

  static bool isValidGtfsTime(String raw) =>
      GtfsCsvParser.parseGtfsTimeSeconds(raw) != null;
}
