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
    final lines = _groupLines(
      name: report.groupName,
      hamlet: report.hamlet,
      village: report.village,
      district: report.district,
      regency: report.regency,
      contactName: report.contactName,
      phone: report.phone,
    );
    lines.addAll([
      '',
      'Tanggal : ${date.day} ${_months[date.month - 1]} ${date.year}',
      'Lokasi Pengiriman:',
      report.deliveryLocation,
      '',
      'Distribusi Sebanyak : ${report.quantity} ${_capitalize(report.unit)}',
      if (report.additionalNote.isNotEmpty) '',
      if (report.additionalNote.isNotEmpty)
        'Keterangan : ${report.additionalNote}',
    ]);
    return lines.join('\n');
  }

  static String formatGroup(Poktan group) {
    final lines = _groupLines(
      name: group.name,
      hamlet: group.hamlet,
      village: group.village,
      district: group.district,
      regency: group.regency,
      contactName: group.contactName,
      phone: group.phone,
    );
    if (group.deliveryLocation.isNotEmpty) {
      lines.addAll(['', 'Lokasi Pengiriman:', group.deliveryLocation]);
    }
    if (group.description.isNotEmpty) {
      lines.addAll(['', 'Keterangan : ${group.description}']);
    }
    lines.addAll(['', 'Distribusi Sebanyak :']);
    return lines.join('\n');
  }

  static List<String> _groupLines({
    required String name,
    required String hamlet,
    required String village,
    required String district,
    required String regency,
    required String contactName,
    required String phone,
  }) {
    final address = [
      district.trim(),
      regency.trim(),
    ].where((part) => part.isNotEmpty).join(', ');
    return [
      'KELOMPOK TANI ${name.trim().toUpperCase()}',
      '',
      if (hamlet.isNotEmpty) 'Dusun : $hamlet',
      if (village.isNotEmpty) 'Desa : $village',
      if (address.isNotEmpty) 'Kecamatan : $address',
      '',
      if (contactName.isNotEmpty) 'Nama : $contactName',
      if (phone.isNotEmpty) 'No. HP : $phone',
      if (contactName.isNotEmpty || phone.isNotEmpty) '',
    ];
  }

  static String _capitalize(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return trimmed;
    return '${trimmed[0].toUpperCase()}${trimmed.substring(1)}';
  }
}
