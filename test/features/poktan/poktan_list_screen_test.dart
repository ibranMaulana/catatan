import 'package:catatan_bapak/app/app_theme.dart';
import 'package:catatan_bapak/features/poktan/poktan_list_screen.dart';
import 'package:catatan_bapak/features/poktan/poktan_models.dart';
import 'package:catatan_bapak/features/poktan/poktan_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('shows search, add, and copy controls', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: PoktanListScreen(
          repository: _FakePoktanRepository(const [
            Poktan(
              name: 'Gema Ripah',
              village: 'Plintahan',
              deliveryLocation: 'Area perkebunan belakang pasar',
            ),
          ]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Poktan'), findsOneWidget);
    expect(find.text('Cari nama kelompok'), findsOneWidget);
    expect(find.text('Tambah kelompok'), findsOneWidget);
    expect(find.text('Salin teks'), findsOneWidget);
  });

  testWidgets('offers local JSON import when the active list is empty', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: PoktanListScreen(repository: _FakePoktanRepository(const [])),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Impor data JSON'), findsOneWidget);
  });
}

class _FakePoktanRepository extends PoktanRepository {
  _FakePoktanRepository(this.groups);

  final List<Poktan> groups;

  @override
  Future<List<Poktan>> getGroups({
    required bool archived,
    String query = '',
  }) async {
    if (archived) return const [];
    final normalizedQuery = query.toLowerCase();
    return groups
        .where((group) => group.name.toLowerCase().contains(normalizedQuery))
        .toList();
  }
}
