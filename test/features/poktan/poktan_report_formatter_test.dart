import 'package:catatan_bapak/features/poktan/poktan_models.dart';
import 'package:catatan_bapak/features/poktan/poktan_report_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('group copy template leaves distribution amount blank', () {
    final text = PoktanReportFormatter.formatGroup(
      const Poktan(
        name: 'Gema Ripah',
        village: 'Plintahan',
        deliveryLocation: 'Area perkebunan belakang pasar',
      ),
    );

    expect(
      text,
      contains('Lokasi Pengiriman:\nArea perkebunan belakang pasar'),
    );
    expect(text, endsWith('Distribusi Sebanyak :'));
  });
}
