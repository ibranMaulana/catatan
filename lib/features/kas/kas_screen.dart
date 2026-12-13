import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import 'kas_form_screens.dart';
import 'kas_models.dart';
import 'kas_report_formatter.dart';
import 'kas_report_screen.dart';
import 'kas_repository.dart';

class KasScreen extends StatefulWidget {
  const KasScreen({super.key, this.repository});

  final KasRepository? repository;

  @override
  State<KasScreen> createState() => _KasScreenState();
}

class _KasScreenState extends State<KasScreen> {
  late final KasRepository _repository;
  late Future<_KasDashboard> _dashboard;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? KasRepository();
    _dashboard = _loadDashboard();
  }

  Future<_KasDashboard> _loadDashboard() async {
    final account = await _repository.getAccount();
    if (account == null) return const _KasDashboard(account: null);
    final balance = await _repository.getBalance();
    final transactions = await _repository.getTransactions();
    return _KasDashboard(
      account: account,
      balance: balance,
      transactions: transactions,
    );
  }

  void _reload() {
    setState(() {
      _dashboard = _loadDashboard();
    });
  }

  Future<void> _openAccountForm(KasAccount? account) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) =>
            KasAccountFormScreen(repository: _repository, account: account),
      ),
    );
    if (mounted && saved == true) _reload();
  }

  Future<void> _openTransactionForm([KasTransaction? transaction]) async {
    final saved = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (context) => KasTransactionFormScreen(
          repository: _repository,
          transaction: transaction,
        ),
      ),
    );
    if (mounted && saved != null) _reload();
  }

  Future<void> _openReport() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => KasReportScreen(repository: _repository),
      ),
    );
  }

  Future<void> _confirmTrash(KasTransaction transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: const Text(
          'Transaksi akan dipindahkan ke sampah dan tidak dihitung dalam saldo. '
          'Transaksi tetap bisa dipulihkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Pindahkan ke sampah'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _repository.moveTransactionToTrash(transaction.id!);
      if (mounted) _reload();
    } on Exception {
      if (mounted) _showTransactionError();
    } on StateError {
      if (mounted) _showTransactionError();
    }
  }

  void _showTransactionError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transaksi belum berubah. Coba lagi.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kas'),
        actions: [
          FutureBuilder<_KasDashboard>(
            future: _dashboard,
            builder: (context, snapshot) {
              if (snapshot.data?.account == null) {
                return const SizedBox.shrink();
              }
              return IconButton(
                tooltip: 'Laporan kas',
                onPressed: _openReport,
                icon: const Icon(Icons.receipt_long_outlined),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FutureBuilder<_KasDashboard>(
        future: _dashboard,
        builder: (context, snapshot) {
          if (snapshot.data?.account == null) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            onPressed: () => _openTransactionForm(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Tambah transaksi'),
          );
        },
      ),
      body: FutureBuilder<_KasDashboard>(
        future: _dashboard,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Data kas tidak bisa dibuka. Silakan coba lagi.'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!;
          final account = data.account;
          if (account == null) {
            return _FirstAccount(onSetUp: () => _openAccountForm(null));
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 104),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Saldo sekarang',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        KasReportFormatter.formatRupiah(data.balance ?? 0),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Saldo awal: '
                        '${KasReportFormatter.formatRupiah(account.openingBalance)}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _openAccountForm(account),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Ubah saldo awal'),
              ),
              const SizedBox(height: 24),
              Text(
                'Transaksi terakhir',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (data.transactions.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'Belum ada transaksi. Tekan “Tambah transaksi” untuk mulai.',
                    style: Theme.of(context).textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                )
              else
                Card(
                  child: Column(
                    children: [
                      for (
                        var index = 0;
                        index < data.transactions.length;
                        index++
                      ) ...[
                        _TransactionTile(
                          transaction: data.transactions[index],
                          onTap: () =>
                              _openTransactionForm(data.transactions[index]),
                          onDelete: () =>
                              _confirmTrash(data.transactions[index]),
                        ),
                        if (index < data.transactions.length - 1)
                          const Divider(),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _KasDashboard {
  const _KasDashboard({
    required this.account,
    this.balance,
    this.transactions = const [],
  });

  final KasAccount? account;
  final int? balance;
  final List<KasTransaction> transactions;
}

class _FirstAccount extends StatelessWidget {
  const _FirstAccount({required this.onSetUp});

  final VoidCallback onSetUp;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ExcludeSemantics(
              child: Icon(
                Icons.account_balance_wallet_outlined,
                size: 56,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Kas belum diatur',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Masukkan saldo awal dan tanggal mulai sebelum mencatat transaksi.',
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onSetUp,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Atur saldo awal'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.transaction,
    required this.onTap,
    required this.onDelete,
  });

  final KasTransaction transaction;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final amount = KasReportFormatter.formatRupiah(transaction.amount);
    final prefix = transaction.isIncome ? '+' : '−';
    final color = transaction.isIncome ? AppColors.income : AppColors.expense;
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 16, right: 4),
      title: Text(
        transaction.description,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${transaction.isIncome ? 'Pemasukan' : 'Pengeluaran'} · '
        '${_formatDate(transaction.date)}',
      ),
      onTap: onTap,
      trailing: SizedBox(
        width: 144,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                '$prefix $amount',
                textAlign: TextAlign.end,
                maxLines: 2,
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Pindahkan transaksi ke sampah',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded),
              color: AppColors.expense,
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(String value) {
    final date = DateTime.parse(value);
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
