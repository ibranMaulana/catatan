import 'package:catatan_bapak/features/payroll/payroll_models.dart';
import 'package:catatan_bapak/web_preview/web_preview_app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'new payroll recap copies names and defaults to Monday-Saturday',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const WebPreviewApp());
      await tester.tap(find.text('Gaji mingguan').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buat rekap mingguan'));
      await tester.pumpAndSettle();

      final range = PayrollPeriodRange.forDate(DateTime.now());
      final fields = tester
          .widgetList<TextFormField>(find.byType(TextFormField))
          .toList();
      expect(fields, hasLength(18));
      expect(fields[0].controller!.text, _dateKey(range.startDate));
      expect(fields[1].controller!.text, _dateKey(range.endDate));
      expect(
        [
          fields[2],
          fields[6],
          fields[10],
          fields[14],
        ].map((field) => field.controller!.text),
        ['Sutanto Adhi', 'Ardiansyah', 'Buadi Efendi', 'Mustofa'],
      );
      expect(
        [
          fields[3],
          fields[4],
          fields[5],
          fields[7],
          fields[8],
          fields[9],
          fields[11],
          fields[12],
          fields[13],
          fields[15],
          fields[16],
          fields[17],
        ].every((field) => field.controller!.text.isEmpty),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('group form can be opened and cancelled', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const WebPreviewApp());

    await tester.tap(find.text('Poktan').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Gema Ripah'), findsOneWidget);
    expect(find.text('Riwayat distribusi'), findsNothing);
    expect(find.text('Salin teks'), findsOneWidget);

    await tester.tap(find.text('Tambah kelompok'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Nama kelompok *'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Nama kelompok *'), findsNothing);
  });
}

String _dateKey(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}
