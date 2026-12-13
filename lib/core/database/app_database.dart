import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._({required this._factory, required this._databasePath});

  @visibleForTesting
  AppDatabase.forTesting({
    required DatabaseFactory factory,
    required String databasePath,
  }) : this._(factory: factory, databasePath: () async => databasePath);

  static const fileName = 'catatan_bapak.db';
  static const schemaVersion = 1;

  static final AppDatabase instance = AppDatabase._(
    factory: databaseFactory,
    databasePath: () async => join(await getDatabasesPath(), fileName),
  );

  final DatabaseFactory _factory;
  final Future<String> Function() _databasePath;
  Future<Database>? _database;

  Future<Database> get database {
    final currentDatabase = _database;
    if (currentDatabase != null) {
      return currentDatabase;
    }

    late final Future<Database> openingDatabase;
    openingDatabase = _openDatabase().catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      if (identical(_database, openingDatabase)) {
        _database = null;
      }
      Error.throwWithStackTrace(error, stackTrace);
    });
    _database = openingDatabase;
    return openingDatabase;
  }

  Future<String> get databasePath => _databasePath();

  Future<Database> openReadOnlyDatabase(String path) {
    return _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
    );
  }

  Future<void> flushAndClose() async {
    final database = await this.database;
    await database.rawQuery('PRAGMA wal_checkpoint(FULL)');
    await close();
  }

  Future<Database> _openDatabase() async {
    final path = await _databasePath();
    return _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (database) async {
          await database.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _createSchema,
      ),
    );
  }

  Future<void> close() async {
    final currentDatabase = _database;
    if (currentDatabase == null) return;

    final database = await currentDatabase;
    await database.close();
    _database = null;
  }

  Future<void> _createSchema(Database database, int version) async {
    await database.execute('''
      CREATE TABLE poktan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        hamlet TEXT NOT NULL DEFAULT '',
        village TEXT NOT NULL DEFAULT '',
        district TEXT NOT NULL DEFAULT '',
        regency TEXT NOT NULL DEFAULT '',
        contact_name TEXT NOT NULL DEFAULT '',
        phone TEXT NOT NULL DEFAULT '',
        delivery_location TEXT NOT NULL DEFAULT '',
        description TEXT NOT NULL DEFAULT '',
        record_state TEXT NOT NULL DEFAULT 'active'
          CHECK (record_state IN ('active', 'archived', 'trash')),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE poktan_reports (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        poktan_id INTEGER REFERENCES poktan(id) ON DELETE SET NULL,
        report_date TEXT NOT NULL,
        quantity INTEGER NOT NULL CHECK (quantity > 0),
        unit TEXT NOT NULL,
        delivery_location TEXT NOT NULL DEFAULT '',
        additional_note TEXT NOT NULL DEFAULT '',
        group_name_snapshot TEXT NOT NULL,
        hamlet_snapshot TEXT NOT NULL DEFAULT '',
        village_snapshot TEXT NOT NULL DEFAULT '',
        district_snapshot TEXT NOT NULL DEFAULT '',
        regency_snapshot TEXT NOT NULL DEFAULT '',
        contact_name_snapshot TEXT NOT NULL DEFAULT '',
        phone_snapshot TEXT NOT NULL DEFAULT '',
        record_state TEXT NOT NULL DEFAULT 'active'
          CHECK (record_state IN ('active', 'archived', 'trash')),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE kas_accounts (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        opening_balance INTEGER NOT NULL,
        start_date TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE kas_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        account_id INTEGER NOT NULL REFERENCES kas_accounts(id),
        transaction_date TEXT NOT NULL,
        type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
        description TEXT NOT NULL,
        amount INTEGER NOT NULL CHECK (amount >= 0),
        record_state TEXT NOT NULL DEFAULT 'active'
          CHECK (record_state IN ('active', 'archived', 'trash')),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE payroll_periods (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL CHECK (end_date >= start_date),
        record_state TEXT NOT NULL DEFAULT 'active'
          CHECK (record_state IN ('active', 'archived', 'trash')),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE payroll_details (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        period_id INTEGER NOT NULL
          REFERENCES payroll_periods(id) ON DELETE CASCADE,
        worker_name TEXT NOT NULL,
        work_days INTEGER CHECK (work_days IS NULL OR work_days >= 0),
        work_hours INTEGER CHECK (work_hours IS NULL OR work_hours >= 0),
        wage_amount INTEGER CHECK (wage_amount IS NULL OR wage_amount >= 0),
        position INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL DEFAULT '',
        body TEXT NOT NULL DEFAULT '',
        record_state TEXT NOT NULL DEFAULT 'active'
          CHECK (record_state IN ('active', 'archived', 'trash')),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await database.execute(
      'CREATE INDEX idx_poktan_state_name ON poktan(record_state, name)',
    );
    await database.execute(
      'CREATE INDEX idx_poktan_reports_group_date '
      'ON poktan_reports(poktan_id, report_date)',
    );
    await database.execute(
      'CREATE INDEX idx_kas_transactions_account_date '
      'ON kas_transactions(account_id, transaction_date, id)',
    );
    await database.execute(
      'CREATE INDEX idx_kas_transactions_state_date '
      'ON kas_transactions(record_state, transaction_date)',
    );
    await database.execute(
      'CREATE INDEX idx_payroll_periods_state_dates '
      'ON payroll_periods(record_state, start_date, end_date)',
    );
    await database.execute(
      'CREATE INDEX idx_payroll_details_period_position '
      'ON payroll_details(period_id, position)',
    );
    await database.execute(
      'CREATE INDEX idx_notes_state_updated '
      'ON notes(record_state, updated_at)',
    );
  }
}
