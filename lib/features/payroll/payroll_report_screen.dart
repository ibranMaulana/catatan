import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'payroll_models.dart';
import 'payroll_report_formatter.dart';
import 'payroll_repository.dart';

class PayrollReportScreen extends StatefulWidget {
  const PayrollReportScreen({
    required this.periodId,
    required this.repository,
    required this.onEdit,
    required this.onChanged,
    super.key,
  });

  final int periodId;
  final PayrollRepository repository;
  final Future<void> Function() onEdit;
  final VoidCallback onChanged;

  @override
  State<PayrollReportScreen> createState() => _PayrollReportScreenState();
}

class _PayrollReportScreenState extends State<PayrollReportScreen> {
  late Future<PayrollPeriod> _period;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _period = widget.repository.getPeriod(widget.periodId);
  }

  Future<void> _edit() async {
    await widget.onEdit();
    if (mounted) {
      setState(_reload);
      widget.onChanged();
    }
  }

  Future<void> _copy(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Rekap gaji disalin.')));
      }
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rekap belum bisa disalin. Coba lagi.')),
        );
      }
    }
  }

  Future<void> _share(String text) async {
    try {
      final result = await SharePlus.instance.share(
        ShareParams(text: text, subject: 'Rekap gaji mingguan'),
      );
      if (!mounted) return;
      final message = switch (result.status) {
        ShareResultStatus.success => 'Rekap siap dibagikan.',
        ShareResultStatus.dismissed => 'Berbagi dibatalkan.',
        ShareResultStatus.unavailable => 'Menu berbagi tidak tersedia.',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rekap belum bisa dibagikan.')),
        );
      }
    }
  }

  Future<void> _moveToTrash() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pindahkan rekap ke sampah?'),
        content: const Text('Rekap ini dapat dipulihkan dari menu sampah.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Pindahkan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.repository.movePeriodToTrash(widget.periodId);
      if (mounted) {
        widget.onChanged();
        Navigator.of(context).pop();
      }
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rekap belum dipindahkan. Coba lagi.')),
        );
      }
    } on StateError {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rekap belum dipindahkan. Coba lagi.')),
        );
      }
    }
  }

  Future<void> _archive() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Arsipkan rekap gaji?'),
        content: const Text(
          'Rekap tetap tersimpan dan bisa dipulihkan dari arsip.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Arsipkan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.repository.setPeriodState(widget.periodId, 'archived');
      if (mounted) {
        widget.onChanged();
        Navigator.of(context).pop();
      }
    } on Exception {
      if (mounted) _showStateError();
    } on StateError {
      if (mounted) _showStateError();
    }
  }

  void _showStateError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Rekap belum berubah. Coba lagi.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rekap gaji'),
        actions: [
          IconButton(
            tooltip: 'Ubah rekap',
            onPressed: _edit,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: FutureBuilder<PayrollPeriod>(
        future: _period,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Rekap gaji tidak bisa dibuka.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final period = snapshot.data!;
          final text = PayrollReportFormatter.format(period);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Text(
                'Periksa teks, lalu salin atau bagikan.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: SelectableText(
                    text,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => _copy(text),
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Salin teks'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _share(text),
                icon: const Icon(Icons.share_outlined),
                label: const Text('Bagikan'),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _archive,
                icon: const Icon(Icons.archive_outlined),
                label: const Text('Arsipkan rekap'),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _moveToTrash,
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Pindahkan ke sampah'),
              ),
            ],
          );
        },
      ),
    );
  }
}
