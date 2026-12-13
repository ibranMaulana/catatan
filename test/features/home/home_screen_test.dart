import 'package:catatan_bapak/app/app_theme.dart';
import 'package:catatan_bapak/features/home/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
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

  testWidgets('opens a module and provides a plain return action', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
    );

    await tester.tap(find.byKey(const ValueKey('module-kas')));
    await tester.pumpAndSettle();

    expect(find.text('Kas belum tersedia'), findsOneWidget);
    expect(find.text('Kembali ke menu'), findsOneWidget);

    await tester.tap(find.text('Kembali ke menu'));
    await tester.pumpAndSettle();

    expect(find.text('Mau mencatat apa?'), findsOneWidget);
  });
}
