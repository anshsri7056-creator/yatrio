import 'dart:convert';
import 'dart:io';

import 'importer/gtfs_importer.dart';

Future<void> main(List<String> args) async {
  var zipPath = 'gtfs/source/staticData.zip';
  var outPath = 'gtfs/out/transit.db';
  var gzOutPath = '../frontend/assets/database/transit.db.gz';
  var city = 'Delhi';
  int? maxTrips;

  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--zip':
        if (i + 1 < args.length) zipPath = args[++i];
      case '--out':
        if (i + 1 < args.length) outPath = args[++i];
      case '--city':
        if (i + 1 < args.length) city = args[++i];
      case '--sample':
        maxTrips = 1500;
    }
  }

  if (!File(zipPath).existsSync()) {
    stderr.writeln('GTFS zip not found at: $zipPath');
    exitCode = 1;
    return;
  }

  stdout.writeln('Building GTFS transit.db from $zipPath (city: $city)...');
  final importer = GtfsImporter();
  final sw = Stopwatch()..start();
  final report = await importer.importFromZip(
    zipPath: zipPath,
    outputDbPath: outPath,
    cityName: city,
    isDemo: true,
    maxTrips: maxTrips,
    onProgress: (msg) => stdout.writeln('  -> $msg'),
  );
  sw.stop();

  final rawBytes = File(outPath).readAsBytesSync();
  final gzBytes = gzip.encode(rawBytes);
  final gzFile = File(gzOutPath);
  gzFile.parent.createSync(recursive: true);
  gzFile.writeAsBytesSync(gzBytes, flush: true);

  final reportJson = const JsonEncoder.withIndent('  ').convert(report.toJson());
  final reportFile = File('gtfs/reports/delhi_import_report.json');
  reportFile.parent.createSync(recursive: true);
  reportFile.writeAsStringSync(reportJson);

  stdout.writeln(
    'Done in ${sw.elapsed.inSeconds}s -> $outPath (${(rawBytes.length / (1024 * 1024)).toStringAsFixed(1)} MB) '
    '& $gzOutPath (${(gzBytes.length / (1024 * 1024)).toStringAsFixed(1)} MB)',
  );
  stdout.writeln('Report written to ${reportFile.path}');
  stdout.writeln(reportJson);
}
