import 'package:catatan_bapak/app/app_theme.dart';
import 'package:catatan_bapak/features/home/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('shows clear entry points for the five main areas', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
    );

    expect(find.text('Mau mencatat apa?'), findsOneWidget);
    expect(find.text('Poktan'), findsOneWidget);
    expect(find.text('Kas'), findsOneWidget);
    expect(find.text('Gaji mingguan'), findsOneWidget);
    expect(find.text('Catatan bebas'), findsOneWidget);
    expect(find.text('Arsip dan pengaturan'), findsOneWidget);
  });

  testWidgets('opens archive and trash management', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
    );

    await tester.tap(find.byKey(const ValueKey('module-more')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Arsip dan sampah'), findsOneWidget);
    expect(find.text('Arsip'), findsOneWidget);
    expect(find.text('Sampah'), findsOneWidget);
  });
}
