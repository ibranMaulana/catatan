import 'dart:io';

import 'package:catatan_bapak/app/app_theme.dart';
import 'package:catatan_bapak/core/database/app_database.dart';
import 'package:catatan_bapak/features/poktan/poktan_list_screen.dart';
import 'package:catatan_bapak/features/poktan/poktan_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory temporaryDirectory;
  late AppDatabase appDatabase;
  late PoktanRepository repository;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'catatan_poktan_ui_test_',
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

  testWidgets('shows clear search and add controls', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: PoktanListScreen(repository: repository),
      ),
    );
    expect(find.text('Poktan'), findsOneWidget);
    expect(find.text('Cari nama kelompok'), findsOneWidget);
    expect(find.text('Tambah kelompok'), findsOneWidget);
  });
}
