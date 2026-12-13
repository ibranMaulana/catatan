import 'dart:io';

import 'package:catatan_bapak/core/database/app_database.dart';
import 'package:catatan_bapak/features/poktan/poktan_models.dart';
import 'package:catatan_bapak/features/poktan/poktan_report_formatter.dart';
import 'package:catatan_bapak/features/poktan/poktan_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory temporaryDirectory;
  late AppDatabase appDatabase;
  late PoktanRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'catatan_poktan_test_',
    );
    appDatabase = AppDatabase.forTesting(
      factory: databaseFactoryFfi,
      databasePath: join(temporaryDirectory.path, 'test.db'),
    );
    repository = PoktanRepository(appDatabase: appDatabase);
  });

  tearDown(() async {
    await appDatabase.close();
    await temporaryDirectory.delete(recursive: true);
  });

  test('saves, searches, edits, and archives a group', () async {
    final id = await repository.saveGroup(
      const Poktan(name: 'Gema Ripah', village: 'Plintahan'),
    );

    expect(
      await repository.getGroups(archived: false, query: 'gema'),
      hasLength(1),
    );
    expect(
      await repository.getGroups(archived: false, query: 'tidak ada'),
      isEmpty,
    );

    await repository.saveGroup(
      Poktan(id: id, name: 'Gema Ripah Baru', village: 'Plintahan'),
    );
    expect((await repository.getGroup(id)).name, 'Gema Ripah Baru');

    await repository.setGroupState(id, 'archived');
    expect(await repository.getGroups(archived: false), isEmpty);
    expect((await repository.getGroups(archived: true)).single.id, id);
  });

  test(
    'stores a report snapshot and formats it independently of later edits',
    () async {
      final groupId = await repository.saveGroup(
        const Poktan(
          name: 'Gema Ripah',
          hamlet: 'Mlaten',
          village: 'Plintahan',
          district: 'Pandaan',
          regency: 'Pasuruan',
          contactName: 'Bpk. Poniman',
          phone: '+62 857-9085-6870',
          deliveryLocation: 'Area perkebunan belakang pasar',
        ),
      );
      final reportId = await repository.addReport(
        groupId: groupId,
        date: DateTime(2026, 12, 12),
        quantity: 214,
        unit: 'karung',
        deliveryLocation: 'Area perkebunan belakang pasar',
        additionalNote: '',
      );

      await repository.saveGroup(
        Poktan(id: groupId, name: 'Nama Baru', contactName: 'Nama Baru'),
      );
      final report = await repository.getReport(reportId);
      final text = PoktanReportFormatter.format(report);

      expect(report.groupName, 'Gema Ripah');
      expect(report.contactName, 'Bpk. Poniman');
      expect(text, contains('KELOMPOK TANI GEMA RIPAH'));
      expect(text, contains('Kecamatan : Pandaan, Pasuruan'));
      expect(text, contains('Distribusi Sebanyak : 214 Karung'));
      expect(text, contains('Tanggal : 12 Desember 2026'));
      expect(text, isNot(contains('Nama Baru')));
    },
  );
}
