import 'package:catatan_bapak/app/app_theme.dart';
import 'package:catatan_bapak/features/payroll/payroll_form_screen.dart';
import 'package:catatan_bapak/features/payroll/payroll_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets(
    'copies prior names automatically and leaves weekly inputs empty',
    (tester) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: PayrollFormScreen(
            repository: _FakePayrollRepository(['Sutanto Adhi', 'Ardiansyah']),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final fields = tester
          .widgetList<TextFormField>(find.byType(TextFormField))
          .toList();
      expect(fields, hasLength(8));
      expect(fields[0].controller!.text, 'Sutanto Adhi');
      expect(fields[4].controller!.text, 'Ardiansyah');
      expect(
        [
          fields[1],
          fields[2],
          fields[3],
          fields[5],
          fields[6],
          fields[7],
        ].every((field) => field.controller!.text.isEmpty),
        isTrue,
      );

      expect(find.text('Salin nama periode sebelumnya'), findsNothing);
    },
  );

  testWidgets('starts with one blank worker when there is no prior recap', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: PayrollFormScreen(repository: _FakePayrollRepository([])),
      ),
    );
    await tester.pumpAndSettle();

    final fields = tester
        .widgetList<TextFormField>(find.byType(TextFormField))
        .toList();
    expect(fields, hasLength(4));
    expect(fields.first.controller!.text, isEmpty);
    expect(
      find.text('Belum ada rekap sebelumnya. Masukkan nama petugas.'),
      findsOneWidget,
    );
  });
}

class _FakePayrollRepository extends PayrollRepository {
  _FakePayrollRepository(this.names);

  final List<String> names;

  @override
  Future<List<String>> getPreviousWorkerNames({
    required DateTime beforeDate,
    int? excludeId,
  }) async {
    return names;
  }
}
