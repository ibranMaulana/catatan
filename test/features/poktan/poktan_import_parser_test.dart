import 'package:catatan_bapak/features/poktan/poktan_import_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'maps Poktan fields, clears link locations, and keeps duplicate rows',
    () {
      const row = {
        'kelompok_tani': 'Kelompok Contoh',
        'desa': 'Desa Contoh',
        'dusun': 'Dusun Contoh',
        'kecamatan': 'Kecamatan Contoh',
        'penanggung_jawab': 'Nama Contoh',
        'no_telp': '+62 812-3456-7890',
        'lokasi_pengiriman': 'https://maps.app.goo.gl/example',
        'distribusi_karung': 25,
      };
      final groups = PoktanImportParser.parse('[${_json(row)}, ${_json(row)}]');

      expect(groups, hasLength(2));
      expect(groups[0].name, 'Kelompok Contoh');
      expect(groups[0].regency, 'Pasuruan');
      expect(groups[0].phone, '+62 812-3456-7890');
      expect(groups[0].deliveryLocation, isEmpty);
      expect(groups[0].recordState, 'active');
    },
  );

  test('keeps plain-text locations and rejects missing names or numeric phones', () {
    final groups = PoktanImportParser.parse(
      '[${_json({'kelompok_tani': 'Kelompok Contoh', 'lokasi_pengiriman': 'Area kebun dekat balai desa'})}]',
    );
    expect(groups.single.deliveryLocation, 'Area kebun dekat balai desa');

    expect(
      () => PoktanImportParser.parse('[{"desa":"Desa Contoh"}]'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => PoktanImportParser.parse(
        '[${_json({'kelompok_tani': 'Kelompok Contoh', 'no_telp': 812345678})}]',
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('rejects invalid and empty JSON lists', () {
    expect(
      () => PoktanImportParser.parse('{"kelompok_tani":"Kelompok Contoh"}'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => PoktanImportParser.parse('[]'),
      throwsA(isA<FormatException>()),
    );
  });
}

String _json(Map<String, Object?> row) {
  final entries = row.entries
      .map((entry) {
        final key = '"${entry.key}"';
        final value = switch (entry.value) {
          String value => '"$value"',
          num value => value.toString(),
          null => 'null',
          _ => throw ArgumentError.value(entry.value),
        };
        return '$key:$value';
      })
      .join(',');
  return '{$entries}';
}
