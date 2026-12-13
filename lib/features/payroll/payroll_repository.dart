import '../../core/database/app_database.dart';

import 'package:sqflite/sqflite.dart';

import 'payroll_models.dart';

class PayrollRepository {
  PayrollRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  final AppDatabase _appDatabase;

  Future<List<PayrollPeriod>> getPeriods() async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'payroll_periods',
      where: 'record_state = ?',
      whereArgs: ['active'],
      orderBy: 'start_date DESC, id DESC',
    );
    final periods = <PayrollPeriod>[];
    for (final row in rows) {
      periods.add(await _periodFromRow(database, row));
    }
    return periods;
  }

  Future<PayrollPeriod> getPeriod(int id) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'payroll_periods',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) throw StateError('Rekap gaji tidak ditemukan.');
    return _periodFromRow(database, rows.single);
  }

  Future<bool> hasDuplicatePeriod({
    required DateTime startDate,
    required DateTime endDate,
    int? excludeId,
  }) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'payroll_periods',
      columns: ['id'],
      where: excludeId == null
          ? 'start_date = ? AND end_date = ? AND record_state != ?'
          : 'start_date = ? AND end_date = ? AND id != ? AND record_state != ?',
      whereArgs: excludeId == null
          ? [_dateOnly(startDate), _dateOnly(endDate), 'trash']
          : [_dateOnly(startDate), _dateOnly(endDate), excludeId, 'trash'],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<List<String>> getPreviousWorkerNames({
    required DateTime beforeDate,
    int? excludeId,
  }) async {
    final database = await _appDatabase.database;
    final periodRows = await database.query(
      'payroll_periods',
      columns: ['id'],
      where: excludeId == null
          ? 'end_date <= ? AND record_state != ?'
          : 'end_date <= ? AND id != ? AND record_state != ?',
      whereArgs: excludeId == null
          ? [_dateOnly(beforeDate), 'trash']
          : [_dateOnly(beforeDate), excludeId, 'trash'],
      orderBy: 'end_date DESC, id DESC',
      limit: 1,
    );
    if (periodRows.isEmpty) return const [];

    final workerRows = await database.query(
      'payroll_details',
      columns: ['worker_name'],
      where: 'period_id = ?',
      whereArgs: [periodRows.single['id']],
      orderBy: 'position, id',
    );
    return workerRows.map((row) => row['worker_name'] as String).toList();
  }

  Future<int> savePeriod({
    int? id,
    required DateTime startDate,
    required DateTime endDate,
    required List<PayrollWorker> workers,
  }) async {
    if (endDate.isBefore(startDate)) {
      throw ArgumentError(
        'Tanggal akhir harus sama atau setelah tanggal awal.',
      );
    }
    if (workers.isEmpty ||
        workers.any((worker) => worker.name.trim().isEmpty)) {
      throw ArgumentError('Nama setiap petugas harus diisi.');
    }
    if (workers.any(
      (worker) =>
          worker.workDays == null ||
          worker.workHours == null ||
          worker.wageAmount == null,
    )) {
      throw ArgumentError('Hari, jam, dan upah setiap petugas harus diisi.');
    }
    if (workers.any(
      (worker) =>
          worker.workDays! < 0 ||
          worker.workHours! < 0 ||
          worker.wageAmount! < 0,
    )) {
      throw ArgumentError('Jumlah hari, jam, dan upah tidak boleh negatif.');
    }

    final database = await _appDatabase.database;
    final now = DateTime.now().toUtc().toIso8601String();
    return database.transaction((transaction) async {
      final values = <String, Object?>{
        'start_date': _dateOnly(startDate),
        'end_date': _dateOnly(endDate),
        'updated_at': now,
      };

      final periodId = id == null
          ? await transaction.insert('payroll_periods', {
              ...values,
              'record_state': 'active',
              'created_at': now,
            })
          : await _updatePeriod(transaction, id, values);

      if (id != null) {
        await transaction.delete(
          'payroll_details',
          where: 'period_id = ?',
          whereArgs: [periodId],
        );
      }

      for (var index = 0; index < workers.length; index++) {
        final worker = workers[index];
        await transaction.insert('payroll_details', {
          'period_id': periodId,
          'worker_name': worker.name.trim(),
          'work_days': worker.workDays,
          'work_hours': worker.workHours,
          'wage_amount': worker.wageAmount,
          'position': index,
          'created_at': now,
          'updated_at': now,
        });
      }
      return periodId;
    });
  }

  Future<int> _updatePeriod(
    Transaction transaction,
    int id,
    Map<String, Object?> values,
  ) async {
    final changed = await transaction.update(
      'payroll_periods',
      values,
      where: 'id = ? AND record_state = ?',
      whereArgs: [id, 'active'],
    );
    if (changed == 0) throw StateError('Rekap gaji tidak ditemukan.');
    return id;
  }

  Future<void> movePeriodToTrash(int id) async {
    await setPeriodState(id, 'trash');
  }

  Future<void> setPeriodState(int id, String state) async {
    if (!const {'active', 'archived', 'trash'}.contains(state)) {
      throw ArgumentError.value(state, 'state');
    }
    final database = await _appDatabase.database;
    final changed = await database.update(
      'payroll_periods',
      {
        'record_state': state,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ? AND record_state != ?',
      whereArgs: [id, 'trash'],
    );
    if (changed == 0) throw StateError('Rekap gaji tidak ditemukan.');
  }

  Future<PayrollPeriod> _periodFromRow(
    DatabaseExecutor database,
    Map<String, Object?> row,
  ) async {
    final id = row['id'] as int;
    final workerRows = await database.query(
      'payroll_details',
      where: 'period_id = ?',
      whereArgs: [id],
      orderBy: 'position, id',
    );
    return PayrollPeriod(
      id: id,
      startDate: row['start_date'] as String,
      endDate: row['end_date'] as String,
      createdAt: row['created_at'] as String,
      workers: workerRows.map(PayrollWorker.fromMap).toList(growable: false),
    );
  }

  String _dateOnly(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
