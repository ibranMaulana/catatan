import 'dart:io';

import 'package:catatan_bapak/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory temporaryDirectory;
  late AppDatabase appDatabase;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'catatan_database_test_',
    );
    appDatabase = AppDatabase.forTesting(
      factory: databaseFactoryFfi,
      databasePath: join(temporaryDirectory.path, 'test.db'),
    );
  });

  tearDown(() async {
    await appDatabase.close();
    await temporaryDirectory.delete(recursive: true);
  });

  test(
    'creates all tables and indexes at the current schema version',
    () async {
      final database = await appDatabase.database;
      final tableRows = await database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final indexRows = await database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index'",
      );

      expect(database.getVersion(), completion(AppDatabase.schemaVersion));
      expect(
        tableRows.map((row) => row['name']),
        containsAll([
          'poktan',
          'poktan_reports',
          'kas_accounts',
          'kas_transactions',
          'payroll_periods',
          'payroll_details',
          'notes',
          'app_settings',
        ]),
      );
      expect(
        indexRows.map((row) => row['name']),
        contains('idx_kas_transactions_account_date'),
      );
    },
  );

  test(
    'enables foreign keys and cascades payroll details on period delete',
    () async {
      final database = await appDatabase.database;
      final foreignKeys = await database.rawQuery('PRAGMA foreign_keys');
      final now = DateTime.utc(2026, 12, 13).toIso8601String();
      final periodId = await database.insert('payroll_periods', {
        'start_date': '2026-12-07',
        'end_date': '2026-12-12',
        'created_at': now,
        'updated_at': now,
      });

      await database.insert('payroll_details', {
        'period_id': periodId,
        'worker_name': 'Sutanto Adhi',
        'position': 0,
        'created_at': now,
        'updated_at': now,
      });
      expect(foreignKeys.single['foreign_keys'], 1);

      await database.delete(
        'payroll_periods',
        where: 'id = ?',
        whereArgs: [periodId],
      );

      expect(await database.query('payroll_details'), isEmpty);
    },
  );
}
