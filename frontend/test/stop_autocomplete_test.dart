import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yatrio/core/database/database_helper.dart';
import 'package:yatrio/core/utils/search_normalizer.dart';
import 'package:yatrio/features/offline_transit/models/route_model.dart';
import 'package:yatrio/features/offline_transit/models/stop_model.dart';
import 'package:yatrio/features/offline_transit/repositories/route_repository.dart';
import 'package:yatrio/features/offline_transit/repositories/stop_repository.dart';
import 'package:yatrio/features/search/services/stop_autocomplete_service.dart';
import 'package:yatrio/features/search/widgets/stop_suggestion_list.dart';

class _FakeStopRepo extends GtfsStopRepository {
  _FakeStopRepo(this._stops, {this.delayByQuery = const {}})
      : super(dbHelper: DatabaseHelper());

  final List<GtfsStopModel> _stops;
  final Map<String, Duration> delayByQuery;

  @override
  Future<List<GtfsStopModel>> searchStops(String query, {int limit = 10}) async {
    final normalized = SearchNormalizer.normalizeLower(query);
    final delay = delayByQuery[normalized];
    if (delay != null) {
      await Future<void>.delayed(delay);
    }
    final matches = _stops
        .where((s) => s.stopName.toLowerCase().contains(normalized))
        .toList();
    matches.sort((a, b) {
      final aPref = a.stopName.toLowerCase().startsWith(normalized) ? 0 : 1;
      final bPref = b.stopName.toLowerCase().startsWith(normalized) ? 0 : 1;
      if (aPref != bPref) return aPref.compareTo(bPref);
      return a.stopName.compareTo(b.stopName);
    });
    return matches.take(limit).toList(growable: false);
  }
}

class _FakeRouteRepo extends GtfsRouteRepository {
  _FakeRouteRepo() : super(dbHelper: DatabaseHelper());

  @override
  Future<List<GtfsRouteModel>> searchRoutes(String query, {int limit = 25}) async =>
      const [];
}

void main() {
  final sampleStops = [
    const GtfsStopModel(
      stopId: '1',
      stopName: 'New Rohini Crossing',
      stopLat: 28.71,
      stopLon: 77.06,
    ),
    const GtfsStopModel(
      stopId: '2',
      stopName: 'Rohini Sec 22 Terminal',
      stopLat: 28.7179,
      stopLon: 77.0639,
    ),
    const GtfsStopModel(
      stopId: '3',
      stopName: 'Kashmere Gate ISBT',
      stopLat: 28.6675,
      stopLon: 77.2282,
    ),
  ];

  group('StopAutocompleteService & StopSuggestionList', () {
    test('normalizes whitespace, case, and ranks prefix matches first',
        () async {
      final svc = StopAutocompleteService(
        stopRepository: _FakeStopRepo(sampleStops),
        routeRepository: _FakeRouteRepo(),
      );

      final res = await svc.searchNow('  rOhInI  ');
      expect(res.stops, hasLength(2));
      expect(res.stops.first.stopName, 'Rohini Sec 22 Terminal');
      expect(res.stops.last.stopName, 'New Rohini Crossing');
    });

    test('requires at least 2 characters before searching', () async {
      final svc = StopAutocompleteService(
        stopRepository: _FakeStopRepo(sampleStops),
        routeRepository: _FakeRouteRepo(),
      );
      final res = await svc.searchNow('R');
      expect(res.stops, isEmpty);
    });

    test('ignores stale results when newer query completes faster', () async {
      final svc = StopAutocompleteService(
        stopRepository: _FakeStopRepo(
          sampleStops,
          delayByQuery: {
            'ro': const Duration(milliseconds: 90),
            'kash': const Duration(milliseconds: 5),
          },
        ),
        routeRepository: _FakeRouteRepo(),
        debounceDuration: const Duration(milliseconds: 10),
      );

      final seenQueries = <String>[];
      svc.debouncedSearch('ro', onResult: (r) => seenQueries.add(r.query));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      svc.debouncedSearch('kash', onResult: (r) => seenQueries.add(r.query));
      await Future<void>.delayed(const Duration(milliseconds: 140));

      expect(seenQueries, ['kash']);
    });

    testWidgets('StopSuggestionList renders empty state when no stop matches',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StopSuggestionList(
              result: const AutocompleteResult(query: 'xyzunknown'),
              isLoading: false,
              onStopSelected: (_) {},
            ),
          ),
        ),
      );
      expect(
        find.text('No Delhi bus stops or routes matched "xyzunknown".'),
        findsOneWidget,
      );
    });
  });
}
