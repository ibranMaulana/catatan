import 'dart:io';

import 'package:catatan_bapak/core/database/app_database.dart';
import 'package:catatan_bapak/features/backup/database_backup_service.dart';
import 'package:catatan_bapak/features/notes/note_models.dart';
import 'package:catatan_bapak/features/notes/notes_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory temporaryDirectory;
  late AppDatabase appDatabase;
  late DatabaseBackupService service;
  late NotesRepository notes;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'catatan_backup_test_',
    );
    appDatabase = AppDatabase.forTesting(
      factory: databaseFactoryFfi,
      databasePath: join(temporaryDirectory.path, 'active.db'),
    );
    service = DatabaseBackupService(appDatabase: appDatabase);
    notes = NotesRepository(appDatabase: appDatabase);
  });

  tearDown(() async {
    await appDatabase.close();
    await temporaryDirectory.delete(recursive: true);
  });

  test('uses the Catatan name and timestamp for backup files', () {
    expect(
      service.createFileName(DateTime(2026, 12, 13, 9, 4, 5)),
      'catatan_backup_20261213_090405.db',
    );
  });

  test(
    'restores a valid backup and preserves the previous database file',
    () async {
      final id = await notes.saveNote(
        const NoteRecord(title: 'Sebelum backup', body: 'Data asli'),
      );
      final backupFile = File(join(temporaryDirectory.path, 'backup.db'));
      await backupFile.writeAsBytes(await service.createBackupBytes());

      await notes.saveNote(
        NoteRecord(id: id, title: 'Perubahan', body: 'Data baru'),
      );
      await service.restoreBackup(backupFile.path);

      final restored = await notes.getNote(id);
      expect(restored.title, 'Sebelum backup');
      expect(restored.body, 'Data asli');
      expect(
        Directory(temporaryDirectory.path)
            .listSync()
            .whereType<File>()
            .any((file) => file.path.contains('sebelum_restore')),
        isTrue,
      );
    },
  );

  test('rejects invalid files without changing active data', () async {
    final id = await notes.saveNote(
      const NoteRecord(title: 'Tetap aman', body: 'Catatan aktif'),
    );
    final invalidFile = File(join(temporaryDirectory.path, 'bukan_backup.db'));
    await invalidFile.writeAsString('bukan file SQLite');

    await expectLater(
      service.restoreBackup(invalidFile.path),
      throwsA(isA<FormatException>()),
    );
    expect((await notes.getNote(id)).title, 'Tetap aman');
  });
}
