import 'dart:io';

import 'package:catatan_bapak/core/database/app_database.dart';
import 'package:catatan_bapak/features/kas/kas_models.dart';
import 'package:catatan_bapak/features/kas/kas_report_formatter.dart';
import 'package:catatan_bapak/features/kas/kas_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory temporaryDirectory;
  late AppDatabase appDatabase;
  late KasRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'catatan_kas_test_',
    );
    appDatabase = AppDatabase.forTesting(
      factory: databaseFactoryFfi,
      databasePath: join(temporaryDirectory.path, 'test.db'),
    );
    repository = KasRepository(appDatabase: appDatabase);
    await repository.saveAccount(
      openingBalance: 64000,
      startDate: DateTime(2026, 12, 11),
    );
  });

  tearDown(() async {
    await appDatabase.close();
    await temporaryDirectory.delete(recursive: true);
  });

  test(
    'recalculates balance when an old transaction is edited or trashed',
    () async {
      final oldExpense = await repository.saveTransaction(
        const KasTransaction(
          date: '2026-12-11',
          type: 'expense',
          description: 'Beli bensin motor',
          amount: 20000,
        ),
      );
      await repository.saveTransaction(
        const KasTransaction(
          date: '2026-12-12',
          type: 'income',
          description: 'Pemasukan',
          amount: 10000,
        ),
      );
      final expense = await repository.saveTransaction(
        const KasTransaction(
          date: '2026-12-12',
          type: 'expense',
          description: 'Beli kopi',
          amount: 15000,
        ),
      );

      expect(await repository.getBalance(), 39000);

      await repository.saveTransaction(
        KasTransaction(
          id: oldExpense,
          date: '2026-12-11',
          type: 'expense',
          description: 'Beli bensin motor',
          amount: 5000,
        ),
      );
      expect(await repository.getBalance(), 54000);

      await repository.moveTransactionToTrash(expense);
      expect(await repository.getBalance(), 69000);
    },
  );

  test(
    'reports period opening, totals, ending balance, and Rupiah text',
    () async {
      await repository.saveTransaction(
        const KasTransaction(
          date: '2026-12-11',
          type: 'expense',
          description: 'Beli gula',
          amount: 9000,
        ),
      );
      await repository.saveTransaction(
        const KasTransaction(
          date: '2026-12-12',
          type: 'income',
          description: 'Pemasukan tambahan',
          amount: 10000,
        ),
      );
      await repository.saveTransaction(
        const KasTransaction(
          date: '2026-12-12',
          type: 'expense',
          description: 'Beli kopi',
          amount: 15000,
        ),
      );

      final report = await repository.getReport(
        startDate: DateTime(2026, 12, 12),
        endDate: DateTime(2026, 12, 12),
      );
      final text = KasReportFormatter.format(report);

      expect(report.openingBalance, 55000);
      expect(report.totalIncome, 10000);
      expect(report.totalExpense, 15000);
      expect(report.closingBalance, 50000);
      expect(text, contains('Saldo awal : Rp55.000'));
      expect(text, contains('Total pemasukan : Rp10.000'));
      expect(text, contains('Saldo akhir : Rp50.000'));
    },
  );

  test(
    'archived transactions stay in cash calculations until trashed',
    () async {
      final id = await repository.saveTransaction(
        const KasTransaction(
          date: '2026-12-11',
          type: 'expense',
          description: 'Belanja kebutuhan',
          amount: 10000,
        ),
      );

      await repository.setTransactionState(id, 'archived');
      expect(await repository.getBalance(), 54000);
      expect(await repository.getTransactions(), isEmpty);
      expect(
        (await repository.getReport(
          startDate: DateTime(2026, 12, 11),
          endDate: DateTime(2026, 12, 11),
        )).totalExpense,
        10000,
      );

      await repository.moveTransactionToTrash(id);
      expect(await repository.getBalance(), 64000);
    },
  );

  test(
    'rejects invalid date order and does not use floating point amounts',
    () async {
      expect(
        repository.getReport(
          startDate: DateTime(2026, 12, 13),
          endDate: DateTime(2026, 12, 12),
        ),
        throwsArgumentError,
      );
      expect(KasReportFormatter.formatRupiah(2220000), 'Rp2.220.000');
    },
  );
}
