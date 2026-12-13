class PayrollWorker {
  const PayrollWorker({
    this.id,
    required this.name,
    this.workDays,
    this.workHours,
    this.wageAmount,
  });

  final int? id;
  final String name;
  final int? workDays;
  final int? workHours;
  final int? wageAmount;

  factory PayrollWorker.fromMap(Map<String, Object?> map) {
    return PayrollWorker(
      id: map['id'] as int,
      name: map['worker_name'] as String,
      workDays: map['work_days'] as int?,
      workHours: map['work_hours'] as int?,
      wageAmount: map['wage_amount'] as int?,
    );
  }
}

class PayrollPeriod {
  const PayrollPeriod({
    this.id,
    required this.startDate,
    required this.endDate,
    required this.workers,
    required this.createdAt,
  });

  final int? id;
  final String startDate;
  final String endDate;
  final List<PayrollWorker> workers;
  final String createdAt;

  int get totalWages =>
      workers.fold<int>(0, (total, worker) => total + (worker.wageAmount ?? 0));
}

class PayrollPeriodRange {
  const PayrollPeriodRange({required this.startDate, required this.endDate});

  final DateTime startDate;
  final DateTime endDate;

  factory PayrollPeriodRange.forDate(DateTime date) {
    final today = DateTime(date.year, date.month, date.day);
    final monday = today.subtract(Duration(days: date.weekday - 1));
    return PayrollPeriodRange(
      startDate: monday,
      endDate: monday.add(const Duration(days: 5)),
    );
  }
}
