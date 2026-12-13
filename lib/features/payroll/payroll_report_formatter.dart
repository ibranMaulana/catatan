import 'payroll_models.dart';

abstract final class PayrollReportFormatter {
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

  static String format(PayrollPeriod period) {
    final lines = <String>[
      'REKAP GAJI MANPOWER',
      '',
      'Periode:',
      formatPeriodRange(period.startDate, period.endDate),
      '',
      for (var index = 0; index < period.workers.length; index++)
        '${index + 1}. ${period.workers[index].name} : '
            '${period.workers[index].workDays}hr ~ '
            '${period.workers[index].workHours} jam = '
            '${formatAmount(period.workers[index].wageAmount ?? 0)}',
      '',
      'Total = ${formatAmount(period.totalWages)}',
    ];
    return lines.join('\n');
  }

  static String formatPeriodRange(String startDate, String endDate) {
    final start = DateTime.parse(startDate);
    final end = DateTime.parse(endDate);
    if (start.year == end.year && start.month == end.month) {
      return '${_day(start)} ~ ${_day(end)} ${_months[end.month - 1]} ${end.year}';
    }
    return '${_periodDate(start)} ~ ${_periodDate(end)}';
  }

  static String formatAmount(int amount) {
    if (amount == 0) return 'Rp0';
    if (amount % 1000 != 0) return 'Rp${_groupDigits(amount)}';
    return '${_groupDigits(amount ~/ 1000)}k';
  }

  static String _groupDigits(int value) {
    final digits = value.abs().toString();
    final grouped = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        grouped.write('.');
      }
      grouped.write(digits[index]);
    }
    return value < 0 ? '-${grouped.toString()}' : grouped.toString();
  }

  static String _periodDate(DateTime date) {
    return '${_day(date)} ${_months[date.month - 1]} ${date.year}';
  }

  static String _day(DateTime date) {
    return date.day.toString().padLeft(2, '0');
  }
}
