import 'kas_models.dart';

abstract final class KasReportFormatter {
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

  static String format(KasReportData report) {
    final start = DateTime.parse(report.startDate);
    final end = DateTime.parse(report.endDate);
    final sameDate = report.startDate == report.endDate;
    final lines = <String>[
      'LAPORAN KAS',
      'Periode : ${_date(start)}${sameDate ? '' : ' - ${_date(end)}'}',
      '',
      'Saldo awal : ${formatRupiah(report.openingBalance)}',
      '',
      if (report.transactions.isEmpty) 'Belum ada transaksi.',
      for (final transaction in report.transactions)
        '${transaction.isIncome ? 'Pemasukan' : 'Pengeluaran'} '
            '(${_date(DateTime.parse(transaction.date))}) - '
            '${transaction.description}: ${formatRupiah(transaction.amount)}',
      '',
      'Total pemasukan : ${formatRupiah(report.totalIncome)}',
      'Total pengeluaran : ${formatRupiah(report.totalExpense)}',
      'Saldo akhir : ${formatRupiah(report.closingBalance)}',
    ];
    return lines.join('\n');
  }

  static String formatTransaction(KasTransaction transaction) {
    final date = DateTime.parse(transaction.date);
    return [
      transaction.isIncome ? 'PEMASUKAN KAS' : 'PENGELUARAN KAS',
      'Tanggal : ${_date(date)}',
      'Keterangan : ${transaction.description}',
      'Nominal : ${formatRupiah(transaction.amount)}',
    ].join('\n');
  }

  static String formatRupiah(int amount) {
    final digits = amount.abs().toString();
    final grouped = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        grouped.write('.');
      }
      grouped.write(digits[index]);
    }
    final sign = amount < 0 ? '-' : '';
    return '$sign${'Rp'}${grouped.toString()}';
  }

  static String _date(DateTime date) {
    return '${date.day} ${_months[date.month - 1]} ${date.year}';
  }
}
