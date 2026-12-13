import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';

class DatabaseBackupService {
  DatabaseBackupService({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  static const _requiredTables = {
    'poktan',
    'poktan_reports',
    'kas_accounts',
    'kas_transactions',
    'payroll_periods',
    'payroll_details',
    'notes',
    'app_settings',
  };

  final AppDatabase _appDatabase;

  String createFileName([DateTime? dateTime]) {
    final date = dateTime ?? DateTime.now();
    final stamp =
        '${date.year}${_twoDigits(date.month)}${_twoDigits(date.day)}_'
        '${_twoDigits(date.hour)}${_twoDigits(date.minute)}'
        '${_twoDigits(date.second)}';
    return 'catatan_bapak_backup_$stamp.db';
  }

  Future<Uint8List> createBackupBytes() async {
    final databasePath = await _appDatabase.databasePath;
    await _appDatabase.flushAndClose();
    try {
      await _validateBackup(databasePath);
      return await File(databasePath).readAsBytes();
    } finally {
      await _appDatabase.database;
    }
  }

  Future<File> createTemporaryBackupFile() async {
    final bytes = await createBackupBytes();
    final file = File(path.join(Directory.systemTemp.path, createFileName()));
    return file.writeAsBytes(bytes, flush: true);
  }

  Future<void> validateBackup(String filePath) => _validateBackup(filePath);

  Future<void> restoreBackup(String sourcePath) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw FileSystemException('File backup tidak ditemukan.', sourcePath);
    }

    final activePath = await _appDatabase.databasePath;
    if (path.equals(path.normalize(sourcePath), path.normalize(activePath))) {
      throw const FormatException(
        'Pilih file backup, bukan database yang sedang digunakan.',
      );
    }
    await _validateBackup(sourcePath);

    final activeFile = File(activePath);
    final timestamp = createFileName().replaceAll('.db', '');
    final stagingFile = File(
      path.join(path.dirname(activePath), '$timestamp.restore.db'),
    );
    final safetyFile = File(
      path.join(path.dirname(activePath), '${timestamp}_sebelum_restore.db'),
    );
    await source.copy(stagingFile.path);
    try {
      await _validateBackup(stagingFile.path);
      await _appDatabase.flushAndClose();

      try {
        await activeFile.copy(safetyFile.path);
        await _removeSidecars(activePath);
        try {
          if (await activeFile.exists()) await activeFile.delete();
          await stagingFile.rename(activePath);
          final restoredDatabase = await _appDatabase.database;
          await _validateOpenDatabase(restoredDatabase);
        } catch (error, stackTrace) {
          await _appDatabase.close();
          await _removeSidecars(activePath);
          await safetyFile.copy(activePath);
          await _appDatabase.database;
          Error.throwWithStackTrace(error, stackTrace);
        }
      } finally {
        if (await stagingFile.exists()) await stagingFile.delete();
      }
    } finally {
      await _appDatabase.database;
    }
  }

  Future<void> _validateBackup(String filePath) async {
    final Database database;
    try {
      database = await _appDatabase.openReadOnlyDatabase(filePath);
    } on DatabaseException {
      throw const FormatException(
        'File yang dipilih bukan backup SQLite yang valid.',
      );
    }
    try {
      try {
        await _validateOpenDatabase(database);
      } on DatabaseException {
        throw const FormatException(
          'File backup rusak atau tidak dapat dibaca.',
        );
      }
    } finally {
      await database.close();
    }
  }

  Future<void> _validateOpenDatabase(Database database) async {
    final integrityRows = await database.rawQuery('PRAGMA integrity_check');
    if (integrityRows.length != 1 ||
        integrityRows.single.values.first != 'ok') {
      throw const FormatException('File database rusak atau tidak lengkap.');
    }

    final versionRows = await database.rawQuery('PRAGMA user_version');
    final version = versionRows.single.values.first as int;
    if (version != AppDatabase.schemaVersion) {
      throw FormatException(
        'Versi file backup tidak didukung (versi $version).',
      );
    }

    final tableRows = await database.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final tables = tableRows.map((row) => row['name'] as String).toSet();
    if (!_requiredTables.every(tables.contains)) {
      throw const FormatException(
        'Struktur file backup tidak cocok dengan aplikasi Catatan Bapak.',
      );
    }

    final foreignKeyErrors = await database.rawQuery(
      'PRAGMA foreign_key_check',
    );
    if (foreignKeyErrors.isNotEmpty) {
      throw const FormatException(
        'File backup memiliki hubungan data yang tidak valid.',
      );
    }
  }

  Future<void> _removeSidecars(String databasePath) async {
    for (final suffix in ['-wal', '-shm']) {
      final sidecar = File('$databasePath$suffix');
      if (await sidecar.exists()) await sidecar.delete();
    }
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');
}
