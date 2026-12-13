import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import 'payroll_form_screen.dart';
import 'payroll_models.dart';
import 'payroll_report_formatter.dart';
import 'payroll_report_screen.dart';
import 'payroll_repository.dart';

class PayrollListScreen extends StatefulWidget {
  const PayrollListScreen({super.key, this.repository});

  final PayrollRepository? repository;

  @override
  State<PayrollListScreen> createState() => _PayrollListScreenState();
}

class _PayrollListScreenState extends State<PayrollListScreen> {
  late final PayrollRepository _repository;
  late Future<List<PayrollPeriod>> _periods;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? PayrollRepository();
    _periods = _repository.getPeriods();
  }

  void _reload() {
    setState(() {
      _periods = _repository.getPeriods();
    });
  }

  Future<void> _openForm([int? periodId]) async {
    final saved = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (context) =>
            PayrollFormScreen(repository: _repository, periodId: periodId),
      ),
    );
    if (mounted && saved != null) _reload();
  }

  Future<void> _openReport(PayrollPeriod period) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => PayrollReportScreen(
          periodId: period.id!,
          repository: _repository,
          onEdit: () => _openForm(period.id),
          onChanged: _reload,
        ),
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gaji mingguan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Buat rekap'),
      ),
      body: FutureBuilder<List<PayrollPeriod>>(
        future: _periods,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Riwayat gaji tidak bisa dibuka.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final periods = snapshot.data!;
          if (periods.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text(
                  'Belum ada rekap gaji. Tekan “Buat rekap” untuk mulai.',
                  style: Theme.of(context).textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 104),
            itemCount: periods.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final period = periods[index];
              return Card(
                child: ListTile(
                  leading: const ExcludeSemantics(
                    child: Icon(
                      Icons.payments_outlined,
                      color: AppColors.primary,
                      size: 30,
                    ),
                  ),
                  title: Text(
                    PayrollReportFormatter.formatPeriodRange(
                      period.startDate,
                      period.endDate,
                    ),
                  ),
                  subtitle: Text(
                    '${period.workers.length} petugas · '
                    'Total ${PayrollReportFormatter.formatAmount(period.totalWages)}',
                  ),
                  trailing: const ExcludeSemantics(
                    child: Icon(Icons.chevron_right_rounded, size: 28),
                  ),
                  onTap: () => _openReport(period),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
