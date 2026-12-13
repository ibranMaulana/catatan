import '../../core/database/app_database.dart';
import 'kas_models.dart';

class KasRepository {
  KasRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  final AppDatabase _appDatabase;

  Future<KasAccount?> getAccount() async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'kas_accounts',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );
    return rows.isEmpty ? null : KasAccount.fromMap(rows.single);
  }

  Future<int> transactionCount() async {
    final database = await _appDatabase.database;
    final rows = await database.rawQuery(
      'SELECT COUNT(*) AS count FROM kas_transactions',
    );
    return rows.single['count'] as int;
  }

  Future<void> saveAccount({
    required int openingBalance,
    required DateTime startDate,
  }) async {
    if (openingBalance < 0) {
      throw ArgumentError.value(openingBalance, 'openingBalance');
    }

    final database = await _appDatabase.database;
    final now = DateTime.now().toUtc().toIso8601String();
    final values = <String, Object?>{
      'opening_balance': openingBalance,
      'start_date': _dateOnly(startDate),
      'updated_at': now,
    };
    final existing = await getAccount();
    if (existing == null) {
      await database.insert('kas_accounts', {
        'id': 1,
        ...values,
        'created_at': now,
      });
    } else {
      await database.update(
        'kas_accounts',
        values,
        where: 'id = ?',
        whereArgs: [1],
      );
    }
  }

  Future<int> getBalance() async {
    final account = await getAccount();
    if (account == null) {
      throw StateError('Saldo awal kas belum diatur.');
    }

    final database = await _appDatabase.database;
    final rows = await database.rawQuery('''
      SELECT COALESCE(SUM(
        CASE WHEN type = 'income' THEN amount ELSE -amount END
      ), 0) AS balance
      FROM kas_transactions
      WHERE record_state != 'trash'
    ''');
    return account.openingBalance + (rows.single['balance'] as int);
  }

  Future<List<KasTransaction>> getTransactions() async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'kas_transactions',
      where: 'record_state = ?',
      whereArgs: ['active'],
      orderBy: 'transaction_date DESC, id DESC',
    );
    return rows.map(KasTransaction.fromMap).toList(growable: false);
  }

  Future<int> saveTransaction(KasTransaction transaction) async {
    if (!const {'income', 'expense'}.contains(transaction.type)) {
      throw ArgumentError.value(transaction.type, 'type');
    }
    if (transaction.amount < 0) {
      throw ArgumentError.value(transaction.amount, 'amount');
    }
    if (transaction.description.trim().isEmpty) {
      throw ArgumentError.value(transaction.description, 'description');
    }

    final database = await _appDatabase.database;
    final now = DateTime.now().toUtc().toIso8601String();
    final values = <String, Object?>{
      'account_id': 1,
      'transaction_date': transaction.date,
      'type': transaction.type,
      'description': transaction.description.trim(),
      'amount': transaction.amount,
      'updated_at': now,
    };

    if (transaction.id == null) {
      return database.insert('kas_transactions', {
        ...values,
        'record_state': 'active',
        'created_at': now,
      });
    }

    final changed = await database.update(
      'kas_transactions',
      values,
      where: 'id = ? AND record_state = ?',
      whereArgs: [transaction.id, 'active'],
    );
    if (changed == 0) {
      throw StateError('Transaksi kas tidak ditemukan.');
    }
    return transaction.id!;
  }

  Future<void> moveTransactionToTrash(int id) async {
    await setTransactionState(id, 'trash');
  }

  Future<void> setTransactionState(int id, String state) async {
    if (!const {'active', 'archived', 'trash'}.contains(state)) {
      throw ArgumentError.value(state, 'state');
    }
    final database = await _appDatabase.database;
    final changed = await database.update(
      'kas_transactions',
      {
        'record_state': state,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ? AND record_state != ?',
      whereArgs: [id, 'trash'],
    );
    if (changed == 0) {
      throw StateError('Transaksi kas tidak ditemukan.');
    }
  }

  Future<KasReportData> getReport({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (endDate.isBefore(startDate)) {
      throw ArgumentError(
        'Tanggal akhir harus sama atau setelah tanggal awal.',
      );
    }

    final account = await getAccount();
    if (account == null) {
      throw StateError('Saldo awal kas belum diatur.');
    }

    final database = await _appDatabase.database;
    final start = _dateOnly(startDate);
    final end = _dateOnly(endDate);
    final earlierRows = await database.rawQuery(
      '''
      SELECT COALESCE(SUM(
        CASE WHEN type = 'income' THEN amount ELSE -amount END
      ), 0) AS balance
      FROM kas_transactions
      WHERE record_state != 'trash' AND transaction_date < ?
      ''',
      [start],
    );
    final transactionRows = await database.query(
      'kas_transactions',
      where: 'record_state != ? AND transaction_date >= ? AND transaction_date <= ?',
      whereArgs: ['trash', start, end],
      orderBy: 'transaction_date, id',
    );
    final transactions = transactionRows
        .map(KasTransaction.fromMap)
        .toList(growable: false);
    final income = transactions
        .where((transaction) => transaction.isIncome)
        .fold<int>(0, (total, transaction) => total + transaction.amount);
    final expense = transactions
        .where((transaction) => !transaction.isIncome)
        .fold<int>(0, (total, transaction) => total + transaction.amount);

    return KasReportData(
      startDate: start,
      endDate: end,
      openingBalance:
          account.openingBalance + (earlierRows.single['balance'] as int),
      transactions: transactions,
      totalIncome: income,
      totalExpense: expense,
    );
  }

  String _dateOnly(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
