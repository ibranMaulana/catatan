class KasAccount {
  const KasAccount({required this.openingBalance, required this.startDate});

  final int openingBalance;
  final String startDate;

  factory KasAccount.fromMap(Map<String, Object?> map) {
    return KasAccount(
      openingBalance: map['opening_balance'] as int,
      startDate: map['start_date'] as String,
    );
  }
}

class KasTransaction {
  const KasTransaction({
    this.id,
    required this.date,
    required this.type,
    required this.description,
    required this.amount,
  });

  final int? id;
  final String date;
  final String type;
  final String description;
  final int amount;

  bool get isIncome => type == 'income';

  factory KasTransaction.fromMap(Map<String, Object?> map) {
    return KasTransaction(
      id: map['id'] as int,
      date: map['transaction_date'] as String,
      type: map['type'] as String,
      description: map['description'] as String,
      amount: map['amount'] as int,
    );
  }
}

class KasReportData {
  const KasReportData({
    required this.startDate,
    required this.endDate,
    required this.openingBalance,
    required this.transactions,
    required this.totalIncome,
    required this.totalExpense,
  });

  final String startDate;
  final String endDate;
  final int openingBalance;
  final List<KasTransaction> transactions;
  final int totalIncome;
  final int totalExpense;

  int get closingBalance => openingBalance + totalIncome - totalExpense;
}
