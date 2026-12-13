import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'poktan_models.dart';
import 'poktan_report_formatter.dart';
import 'poktan_repository.dart';

class PoktanReportFormScreen extends StatefulWidget {
  const PoktanReportFormScreen({
    required this.group,
    required this.repository,
    super.key,
  });

  final Poktan group;
  final PoktanRepository repository;

  @override
  State<PoktanReportFormScreen> createState() => _PoktanReportFormScreenState();
}

class _PoktanReportFormScreenState extends State<PoktanReportFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _quantity;
  late final TextEditingController _unit;
  late final TextEditingController _location;
  late final TextEditingController _note;
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _quantity = TextEditingController();
    _unit = TextEditingController(text: 'Karung');
    _location = TextEditingController(text: widget.group.deliveryLocation);
    _note = TextEditingController();
  }

  @override
  void dispose() {
    _quantity.dispose();
    _unit.dispose();
    _location.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Pilih tanggal laporan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (selected != null && mounted) {
      setState(() => _date = selected);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final id = await widget.repository.addReport(
        groupId: widget.group.id!,
        date: _date,
        quantity: int.parse(_quantity.text),
        unit: _unit.text,
        deliveryLocation: _location.text,
        additionalNote: _note.text,
      );
      if (mounted) Navigator.of(context).pop(id);
    } on Exception {
      if (mounted) {
        setState(() => _saving = false);
        _showSaveError();
      }
    } on StateError {
      if (mounted) {
        setState(() => _saving = false);
        _showSaveError();
      }
    }
  }

  void _showSaveError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Laporan belum tersimpan. Coba lagi.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan distribusi')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: [
              Text(
                widget.group.name,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _chooseDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text('Tanggal: ${_formatDate(_date)}'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _quantity,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Jumlah distribusi *',
                  hintText: 'Contoh: 214',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final quantity = int.tryParse(value ?? '');
                  if (quantity == null || quantity <= 0) {
                    return 'Masukkan jumlah lebih dari 0.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _unit,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Satuan *',
                  hintText: 'Contoh: Karung',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Satuan harus diisi.'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _location,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Lokasi pengiriman',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _note,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Keterangan tambahan',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Menyimpan…' : 'Simpan laporan'),
              ),
            ],
          ),
        ),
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

class PoktanReportDetailScreen extends StatefulWidget {
  const PoktanReportDetailScreen({
    required this.reportId,
    required this.repository,
    super.key,
  });

  final int reportId;
  final PoktanRepository repository;

  @override
  State<PoktanReportDetailScreen> createState() =>
      _PoktanReportDetailScreenState();
}

class _PoktanReportDetailScreenState extends State<PoktanReportDetailScreen> {
  late Future<PoktanReport> _report;

  @override
  void initState() {
    super.initState();
    _report = widget.repository.getReport(widget.reportId);
  }

  Future<void> _copy(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Teks laporan disalin.')));
      }
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Teks belum bisa disalin. Coba lagi.')),
        );
      }
    }
  }

  Future<void> _share(PoktanReport report, String text) async {
    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          text: text,
          subject: 'Laporan distribusi ${report.groupName}',
        ),
      );
      if (!mounted) return;
      final message = switch (result.status) {
        ShareResultStatus.success => 'Laporan siap dibagikan.',
        ShareResultStatus.dismissed => 'Berbagi dibatalkan.',
        ShareResultStatus.unavailable => 'Menu berbagi tidak tersedia.',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan belum bisa dibagikan.')),
        );
      }
    }
  }

  Future<void> _changeState({
    required String state,
    required String title,
    required String message,
    required String action,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.repository.setReportState(widget.reportId, state);
      if (mounted) Navigator.of(context).pop();
    } on Exception {
      if (mounted) _showStateError();
    } on StateError {
      if (mounted) _showStateError();
    }
  }

  void _showStateError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Laporan belum berubah. Coba lagi.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan distribusi')),
      body: FutureBuilder<PoktanReport>(
        future: _report,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Laporan distribusi tidak bisa dibuka.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final report = snapshot.data!;
          final text = PoktanReportFormatter.format(report);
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
                onPressed: () => _share(report, text),
                icon: const Icon(Icons.share_outlined),
                label: const Text('Bagikan'),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => _changeState(
                  state: 'archived',
                  title: 'Arsipkan laporan?',
                  message: 'Laporan tetap tersimpan dan bisa dipulihkan nanti.',
                  action: 'Arsipkan',
                ),
                icon: const Icon(Icons.archive_outlined),
                label: const Text('Arsipkan laporan'),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => _changeState(
                  state: 'trash',
                  title: 'Pindahkan laporan ke sampah?',
                  message: 'Laporan bisa dipulihkan dari menu sampah.',
                  action: 'Pindahkan',
                ),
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
