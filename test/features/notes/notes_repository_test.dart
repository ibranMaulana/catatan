import 'dart:io';

import 'package:catatan_bapak/core/database/app_database.dart';
import 'package:catatan_bapak/features/notes/note_models.dart';
import 'package:catatan_bapak/features/notes/notes_formatter.dart';
import 'package:catatan_bapak/features/notes/notes_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory temporaryDirectory;
  late AppDatabase appDatabase;
  late NotesRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'catatan_notes_test_',
    );
    appDatabase = AppDatabase.forTesting(
      factory: databaseFactoryFfi,
      databasePath: join(temporaryDirectory.path, 'test.db'),
    );
    repository = NotesRepository(appDatabase: appDatabase);
  });

  tearDown(() async {
    await appDatabase.close();
    await temporaryDirectory.delete(recursive: true);
  });

  test('saves, searches, archives, and preserves full note text', () async {
    final longBody = 'Catatan untuk keluarga.\n' * 1000;
    final id = await repository.saveNote(
      NoteRecord(title: 'Nomor penting', body: longBody),
    );
    final note = await repository.getNote(id);

    expect(
      await repository.getNotes(state: 'active', query: 'penting'),
      hasLength(1),
    );
    expect(NotesFormatter.format(note), 'Nomor penting\n\n$longBody');

    await repository.setNoteState(id, 'archived');
    expect(await repository.getNotes(state: 'active'), isEmpty);
    expect(
      (await repository.getNotes(state: 'archived')).single.recordState,
      'archived',
    );
  });

  test('rejects a completely empty note and invalid states', () {
    expect(
      repository.saveNote(const NoteRecord(title: '', body: '')),
      throwsArgumentError,
    );
    expect(repository.getNotes(state: 'trash'), throwsArgumentError);
  });
}
