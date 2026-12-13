import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'kas_models.dart';
import 'kas_report_formatter.dart';
import 'kas_repository.dart';

enum KasReportPeriod { day, month, year, custom }

class KasReportScreen extends StatefulWidget {
  const KasReportScreen({required this.repository, super.key});

  final KasRepository repository;

  @override
  State<KasReportScreen> createState() => _KasReportScreenState();
}

class _KasReportScreenState extends State<KasReportScreen> {
  KasReportPeriod _period = KasReportPeriod.day;
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  late Future<KasReportData> _report;

  @override
  void initState() {
    super.initState();
    _report = _loadReport();
  }

  Future<KasReportData> _loadReport() {
    final (start, end) = _selectedRange();
    return widget.repository.getReport(startDate: start, endDate: end);
  }

  (DateTime, DateTime) _selectedRange() {
    switch (_period) {
      case KasReportPeriod.day:
        return (_startDate, _startDate);
      case KasReportPeriod.month:
        return (
          DateTime(_startDate.year, _startDate.month),
          DateTime(_startDate.year, _startDate.month + 1, 0),
        );
      case KasReportPeriod.year:
        return (DateTime(_startDate.year), DateTime(_startDate.year, 12, 31));
      case KasReportPeriod.custom:
        return (_startDate, _endDate);
    }
  }

  Future<void> _chooseDate({required bool isEnd}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: isEnd ? _endDate : _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: isEnd ? 'Pilih tanggal akhir' : 'Pilih tanggal awal',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (isEnd) {
        _endDate = selected;
      } else {
        _startDate = selected;
        if (_endDate.isBefore(_startDate)) _endDate = _startDate;
      }
      _report = _loadReport();
    });
  }

  void _changePeriod(KasReportPeriod? period) {
    if (period == null) return;
    setState(() {
      _period = period;
      _report = _loadReport();
    });
  }

  Future<void> _copy(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Laporan kas disalin.')));
      }
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Laporan belum bisa disalin. Coba lagi.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan kas')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          DropdownButtonFormField<KasReportPeriod>(
            initialValue: _period,
            decoration: const InputDecoration(
              labelText: 'Jenis laporan',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: KasReportPeriod.day,
                child: Text('Harian'),
              ),
              DropdownMenuItem(
                value: KasReportPeriod.month,
                child: Text('Bulanan'),
              ),
              DropdownMenuItem(
                value: KasReportPeriod.year,
                child: Text('Tahunan'),
              ),
              DropdownMenuItem(
                value: KasReportPeriod.custom,
                child: Text('Pilih tanggal sendiri'),
              ),
            ],
            onChanged: _changePeriod,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _chooseDate(isEnd: false),
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(
              '${_period == KasReportPeriod.custom ? 'Mulai dari' : 'Tanggal'}: '
              '${_formatDate(_startDate)}',
            ),
          ),
          if (_period == KasReportPeriod.custom) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _chooseDate(isEnd: true),
              icon: const Icon(Icons.event_outlined),
              label: Text('Sampai: ${_formatDate(_endDate)}'),
            ),
          ],
          const SizedBox(height: 20),
          FutureBuilder<KasReportData>(
            future: _report,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Laporan belum bisa dibuat. Periksa saldo awal kas.',
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final report = snapshot.data!;
              final text = KasReportFormatter.format(report);
              return Column(
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: SizedBox(
                        width: double.infinity,
                        child: SelectableText(
                          text,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _copy(text),
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text('Salin laporan'),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
