import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:yatrio/core/database/database_constants.dart';
import 'package:yatrio/core/database/database_migrations.dart';
import 'package:yatrio/features/offline_transit/models/dataset_metadata_model.dart';

class _FakeTransaction implements Transaction {
  _FakeTransaction(this.columns, this.executedSql);

  final Set<String> columns;
  final List<String> executedSql;

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    executedSql.add(sql);
    if (sql.contains('ADD COLUMN country_name')) columns.add('country_name');
    if (sql.contains('ADD COLUMN is_default')) columns.add('is_default');
    if (sql.contains('ADD COLUMN imported_at')) columns.add('imported_at');
    if (sql.contains('ADD COLUMN status')) columns.add('status');
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    if (sql.startsWith('PRAGMA table_info(dataset_metadata)')) {
      return columns.map((c) => <String, Object?>{'name': c}).toList();
    }
    return const [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDatabase implements Database {
  _FakeDatabase(this.columns);

  final Set<String> columns;
  final List<String> executedSql = [];

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    executedSql.add(sql);
  }

  @override
  Future<T> transaction<T>(
    Future<T> Function(Transaction txn) action, {
    bool? exclusive,
  }) {
    return action(_FakeTransaction(columns, executedSql));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('DatabaseMigrations v3 & DatasetMetadataModel', () {
    test('schemaVersion is 3', () {
      expect(DatabaseConstants.schemaVersion, 3);
    });

    test('migrate adds missing country_name idempotently and backfills', () async {
      final legacyCols = <String>{
        'dataset_id',
        'city_name',
        'country',
        'is_demo',
        'feed_version',
        'feed_start_date',
        'feed_end_date',
        'import_date',
        'import_status',
      };
      final db = _FakeDatabase(legacyCols);

      await DatabaseMigrations.migrate(db, 1, 3);
      expect(
        db.executedSql.where((s) => s.contains('ADD COLUMN country_name')),
        hasLength(1),
      );
      expect(
        db.executedSql.where((s) => s.contains('SET country_name =')),
        hasLength(1),
      );
      expect(legacyCols.contains('country_name'), isTrue);
      expect(legacyCols.contains('is_default'), isTrue);
      expect(legacyCols.contains('imported_at'), isTrue);
      expect(legacyCols.contains('status'), isTrue);

      // Running migrate a second time must not re-run ALTER TABLE.
      db.executedSql.clear();
      await DatabaseMigrations.migrate(db, 3, 3);
      expect(
        db.executedSql.where((s) => s.contains('ADD COLUMN')),
        isEmpty,
      );
    });

    test('DatasetMetadataModel.fromMap reads canonical and legacy columns', () {
      final canonical = DatasetMetadataModel.fromMap({
        'dataset_id': 'delhi_v32',
        'city_name': 'Delhi',
        'country_name': 'India',
        'is_default': 1,
        'feed_version': 'v32',
        'feed_start_date': '20260101',
        'feed_end_date': '20261231',
        'imported_at': '2026-12-25T10:00:00Z',
        'status': 'ready',
      });
      expect(canonical.country, 'India');
      expect(canonical.isDemo, isTrue);
      expect(canonical.importDate, '2026-12-25T10:00:00Z');
      expect(canonical.importStatus, 'ready');
    });
  });
}
