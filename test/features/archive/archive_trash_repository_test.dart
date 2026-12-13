import 'dart:io';

import 'package:catatan_bapak/core/database/app_database.dart';
import 'package:catatan_bapak/features/archive/archive_trash_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory temporaryDirectory;
  late AppDatabase appDatabase;
  late ArchiveTrashRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'catatan_archive_test_',
    );
    appDatabase = AppDatabase.forTesting(
      factory: databaseFactoryFfi,
      databasePath: join(temporaryDirectory.path, 'test.db'),
    );
    repository = ArchiveTrashRepository(appDatabase: appDatabase);
  });

  tearDown(() async {
    await appDatabase.close();
    await temporaryDirectory.delete(recursive: true);
  });

  test('restores archived records and copies their formatted text', () async {
    final database = await appDatabase.database;
    final now = DateTime.now().toUtc().toIso8601String();
    final id = await database.insert('notes', {
      'title': 'Daftar belanja',
      'body': 'Beras dan gula',
      'record_state': 'archived',
      'created_at': now,
      'updated_at': now,
    });

    final archived = await repository.getItems(state: 'archived');
    expect(archived, hasLength(1));
    expect(archived.single.title, 'Daftar belanja');
    expect(archived.single.copyText, 'Daftar belanja\n\nBeras dan gula');

    await repository.restore(archived.single);
    expect(await repository.getItems(state: 'archived'), isEmpty);
    expect(
      (await database.query(
        'notes',
        where: 'id = ?',
        whereArgs: [id],
      )).single['record_state'],
      'active',
    );
  });

  test('permanently deletes only items already in the trash', () async {
    final database = await appDatabase.database;
    final now = DateTime.now().toUtc().toIso8601String();
    final id = await database.insert('notes', {
      'title': 'Catatan lama',
      'body': 'Isi',
      'record_state': 'trash',
      'created_at': now,
      'updated_at': now,
    });
    final item = (await repository.getItems(state: 'trash')).single;

    await expectLater(
      repository.permanentlyDelete(
        ArchiveTrashItem(
          kind: ArchiveItemKind.note,
          id: id,
          title: item.title,
          subtitle: item.subtitle,
          copyText: item.copyText,
          updatedAt: item.updatedAt,
        ),
      ),
      completes,
    );
    expect(
      await database.query('notes', where: 'id = ?', whereArgs: [id]),
      isEmpty,
    );
  });
}
