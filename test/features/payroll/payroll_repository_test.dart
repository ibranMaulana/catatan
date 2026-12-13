import 'dart:io';

import 'package:catatan_bapak/core/database/app_database.dart';
import 'package:catatan_bapak/features/payroll/payroll_models.dart';
import 'package:catatan_bapak/features/payroll/payroll_report_formatter.dart';
import 'package:catatan_bapak/features/payroll/payroll_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('suggests a Monday-to-Saturday period for the workweek', () {
    final monday = PayrollPeriodRange.forDate(DateTime(2026, 12, 14));
    expect(monday.startDate, DateTime(2026, 12, 14));
    expect(monday.endDate, DateTime(2026, 12, 19));

    final friday = PayrollPeriodRange.forDate(DateTime(2026, 12, 18));
    expect(friday.startDate, DateTime(2026, 12, 14));
    expect(friday.endDate, DateTime(2026, 12, 19));

    final saturday = PayrollPeriodRange.forDate(DateTime(2026, 12, 19));
    expect(saturday.startDate, DateTime(2026, 12, 14));
    expect(saturday.endDate, DateTime(2026, 12, 19));

    final sunday = PayrollPeriodRange.forDate(DateTime(2026, 12, 20));
    expect(sunday.startDate, DateTime(2026, 12, 14));
    expect(sunday.endDate, DateTime(2026, 12, 19));

    final nextMonday = PayrollPeriodRange.forDate(DateTime(2026, 12, 21));
    expect(nextMonday.startDate, DateTime(2026, 12, 21));
    expect(nextMonday.endDate, DateTime(2026, 12, 26));
  });

  late Directory temporaryDirectory;
  late AppDatabase appDatabase;
  late PayrollRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'catatan_payroll_test_',
    );
    appDatabase = AppDatabase.forTesting(
      factory: databaseFactoryFfi,
      databasePath: join(temporaryDirectory.path, 'test.db'),
    );
    repository = PayrollRepository(appDatabase: appDatabase);
  });

  tearDown(() async {
    await appDatabase.close();
    await temporaryDirectory.delete(recursive: true);
  });

  test('copies worker names only and keeps periods independent', () async {
    final oldId = await repository.savePeriod(
      startDate: DateTime(2026, 12, 7),
      endDate: DateTime(2026, 12, 12),
      workers: const [
        PayrollWorker(
          name: 'Sutanto Adhi',
          workDays: 6,
          workHours: 48,
          wageAmount: 690000,
        ),
        PayrollWorker(
          name: 'Ardiansyah',
          workDays: 6,
          workHours: 48,
          wageAmount: 540000,
        ),
        PayrollWorker(
          name: 'Buadi Efendi',
          workDays: 6,
          workHours: 48,
          wageAmount: 540000,
        ),
        PayrollWorker(
          name: 'Mustofa',
          workDays: 5,
          workHours: 40,
          wageAmount: 450000,
        ),
      ],
    );

    expect(
      await repository.hasDuplicatePeriod(
        startDate: DateTime(2026, 12, 7),
        endDate: DateTime(2026, 12, 12),
      ),
      isTrue,
    );

    final names = await repository.getPreviousWorkerNames(
      beforeDate: DateTime(2026, 12, 13),
    );
    expect(names, ['Sutanto Adhi', 'Ardiansyah', 'Buadi Efendi', 'Mustofa']);
    final copiedDraft = PayrollWorker(name: names.first);
    expect(copiedDraft.workDays, isNull);
    expect(copiedDraft.workHours, isNull);
    expect(copiedDraft.wageAmount, isNull);

    final newId = await repository.savePeriod(
      startDate: DateTime(2026, 12, 14),
      endDate: DateTime(2026, 12, 19),
      workers: [
        for (final name in names)
          PayrollWorker(
            name: name,
            workDays: 6,
            workHours: 48,
            wageAmount: 500000,
          ),
      ],
    );

    expect(newId, isNot(oldId));
    expect((await repository.getPeriod(oldId)).totalWages, 2220000);
    expect((await repository.getPeriod(newId)).totalWages, 2000000);
  });

  test('formats the weekly recap and its total consistently', () async {
    final id = await repository.savePeriod(
      startDate: DateTime(2026, 12, 7),
      endDate: DateTime(2026, 12, 12),
      workers: const [
        PayrollWorker(
          name: 'Sutanto Adhi',
          workDays: 6,
          workHours: 48,
          wageAmount: 690000,
        ),
        PayrollWorker(
          name: 'Ardiansyah',
          workDays: 6,
          workHours: 48,
          wageAmount: 540000,
        ),
        PayrollWorker(
          name: 'Buadi Efendi',
          workDays: 6,
          workHours: 48,
          wageAmount: 540000,
        ),
        PayrollWorker(
          name: 'Mustofa',
          workDays: 5,
          workHours: 40,
          wageAmount: 450000,
        ),
      ],
    );

    final period = await repository.getPeriod(id);
    final text = PayrollReportFormatter.format(period);

    expect(text, contains('07 ~ 12 Desember 2026'));
    expect(text, contains('Sutanto Adhi : 6hr ~ 48 jam = 690k'));
    expect(text, contains('Total = 2.220k'));
    expect(PayrollReportFormatter.formatAmount(12345), 'Rp12.345');
    expect(PayrollReportFormatter.formatAmount(0), 'Rp0');
  });
}
