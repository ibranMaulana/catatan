import 'dart:convert';

import 'poktan_models.dart';

class PoktanImportParser {
  static final RegExp _linkPattern = RegExp(
    r'(?:https?://|www\.|maps\.app\.goo\.gl|goo\.gl/maps|google\.[a-z.]+/maps)',
    caseSensitive: false,
  );

  static List<Poktan> parse(String jsonText) {
    final Object? decoded;
    try {
      decoded = jsonDecode(jsonText);
    } on FormatException catch (error) {
      throw FormatException('File JSON tidak bisa dibaca: ${error.message}');
    }

    if (decoded is! List) {
      throw const FormatException(
        'Format file tidak sesuai. JSON harus berisi daftar kelompok tani.',
      );
    }
    final rows = decoded as List<Object?>;
    if (rows.isEmpty) {
      throw const FormatException('File JSON tidak berisi data kelompok.');
    }

    return List<Poktan>.generate(rows.length, (index) {
      final item = rows[index];
      if (item is! Map) {
        throw FormatException(
          'Data kelompok ke-${index + 1} tidak berbentuk objek JSON.',
        );
      }

      final row = Map<String, Object?>.from(item);
      final name = _readText(row, 'kelompok_tani', index, required: true);
      final location = _readText(row, 'lokasi_pengiriman', index);
      final regency = _readText(row, 'kabupaten', index);

      return Poktan(
        name: name,
        hamlet: _readText(row, 'dusun', index),
        village: _readText(row, 'desa', index),
        district: _readText(row, 'kecamatan', index),
        regency: regency.isEmpty ? 'Pasuruan' : regency,
        contactName: _readText(row, 'penanggung_jawab', index),
        phone: _readText(row, 'no_telp', index),
        deliveryLocation: _linkPattern.hasMatch(location) ? '' : location,
        description: _readText(row, 'keterangan', index),
      );
    }, growable: false);
  }

  static String _readText(
    Map<String, Object?> row,
    String field,
    int index, {
    bool required = false,
  }) {
    final value = row[field];
    if (value == null) {
      if (required) {
        throw FormatException(
          'Nama kelompok pada data ke-${index + 1} belum diisi.',
        );
      }
      return '';
    }
    if (value is! String) {
      throw FormatException(
        'Kolom "$field" pada data ke-${index + 1} harus berupa teks.',
      );
    }

    final text = value.trim();
    if (required && text.isEmpty) {
      throw FormatException(
        'Nama kelompok pada data ke-${index + 1} belum diisi.',
      );
    }
    return text;
  }
}
