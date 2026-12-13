import 'poktan_models.dart';

abstract final class PoktanReportFormatter {
  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static String format(PoktanReport report) {
    final date = DateTime.parse(report.reportDate);
    final address = [
      report.district.trim(),
      report.regency.trim(),
    ].where((part) => part.isNotEmpty).join(', ');
    final lines = <String>[
      'KELOMPOK TANI ${report.groupName.trim().toUpperCase()}',
      '',
      if (report.hamlet.isNotEmpty) 'Dusun : ${report.hamlet}',
      if (report.village.isNotEmpty) 'Desa : ${report.village}',
      if (address.isNotEmpty) 'Kecamatan : $address',
      '',
      if (report.contactName.isNotEmpty) 'Nama : ${report.contactName}',
      if (report.phone.isNotEmpty) 'No. HP : ${report.phone}',
      if (report.contactName.isNotEmpty || report.phone.isNotEmpty) '',
      'Tanggal : ${date.day} ${_months[date.month - 1]} ${date.year}',
      'Lokasi Pengiriman:',
      report.deliveryLocation,
      '',
      'Distribusi Sebanyak : ${report.quantity} ${_capitalize(report.unit)}',
      if (report.additionalNote.isNotEmpty) '',
      if (report.additionalNote.isNotEmpty)
        'Keterangan : ${report.additionalNote}',
    ];
    return lines.join('\n');
  }

  static String _capitalize(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return trimmed;
    return '${trimmed[0].toUpperCase()}${trimmed.substring(1)}';
  }
}
