import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'kas_models.dart';
import 'kas_repository.dart';

class KasAccountFormScreen extends StatefulWidget {
  const KasAccountFormScreen({
    required this.repository,
    this.account,
    super.key,
  });

  final KasRepository repository;
  final KasAccount? account;

  @override
  State<KasAccountFormScreen> createState() => _KasAccountFormScreenState();
}

class _KasAccountFormScreenState extends State<KasAccountFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _openingBalance;
  late DateTime _startDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _openingBalance = TextEditingController(
      text: widget.account?.openingBalance.toString() ?? '',
    );
    _startDate = widget.account == null
        ? DateTime.now()
        : DateTime.parse(widget.account!.startDate);
  }

  @override
  void dispose() {
    _openingBalance.dispose();
    super.dispose();
  }

  Future<void> _chooseStartDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Pilih tanggal mulai kas',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (selected != null && mounted) {
      setState(() => _startDate = selected);
    }
  }

  Future<bool> _confirmRecalculation() async {
    if (widget.account == null ||
        await widget.repository.transactionCount() == 0) {
      return true;
    }
    if (!mounted) return false;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Ubah saldo awal?'),
            content: const Text(
              'Saldo akan dihitung ulang dari saldo baru dan semua transaksi. '
              'Riwayat transaksi tetap tersimpan.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Ya, hitung ulang'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (!await _confirmRecalculation() || !mounted) {
        if (mounted) setState(() => _saving = false);
        return;
      }
      await widget.repository.saveAccount(
        openingBalance: int.parse(_openingBalance.text),
        startDate: _startDate,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on Exception {
      if (mounted) {
        setState(() => _saving = false);
        _showError();
      }
    }
  }

  void _showError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saldo awal belum tersimpan. Coba lagi.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.account != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Ubah saldo awal' : 'Atur kas')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                editing
                    ? 'Transaksi lama tidak dihapus. Saldo akan dihitung ulang.'
                    : 'Masukkan saldo yang tersedia saat mulai mencatat.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _openingBalance,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Saldo awal (Rupiah) *',
                  hintText: 'Contoh: 64000',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => int.tryParse(value ?? '') == null
                    ? 'Masukkan saldo awal.'
                    : null,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _chooseStartDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text('Tanggal mulai: ${_formatDate(_startDate)}'),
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
                label: Text(_saving ? 'Menyimpan…' : 'Simpan saldo awal'),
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

class KasTransactionFormScreen extends StatefulWidget {
  const KasTransactionFormScreen({
    required this.repository,
    this.transaction,
    super.key,
  });

  final KasRepository repository;
  final KasTransaction? transaction;

  @override
  State<KasTransactionFormScreen> createState() =>
      _KasTransactionFormScreenState();
}

class _KasTransactionFormScreenState extends State<KasTransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _description;
  late final TextEditingController _amount;
  late DateTime _date;
  String? _type;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final transaction = widget.transaction;
    _description = TextEditingController(text: transaction?.description ?? '');
    _amount = TextEditingController(text: transaction?.amount.toString() ?? '');
    _date = transaction == null
        ? DateTime.now()
        : DateTime.parse(transaction.date);
    _type = transaction?.type;
  }

  @override
  void dispose() {
    _description.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Pilih tanggal transaksi',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (selected != null && mounted) setState(() => _date = selected);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_type == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih pemasukan atau pengeluaran.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final id = await widget.repository.saveTransaction(
        KasTransaction(
          id: widget.transaction?.id,
          date: _date.toIso8601String().substring(0, 10),
          type: _type!,
          description: _description.text,
          amount: int.parse(_amount.text),
        ),
      );
      if (mounted) Navigator.of(context).pop(id);
    } on Exception {
      if (mounted) {
        setState(() => _saving = false);
        _showError();
      }
    } on StateError {
      if (mounted) {
        setState(() => _saving = false);
        _showError();
      }
    }
  }

  Future<void> _archive() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Arsipkan transaksi?'),
        content: const Text(
          'Transaksi tidak dihitung dalam saldo aktif dan bisa dipulihkan dari arsip.',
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
      await widget.repository.setTransactionState(
        widget.transaction!.id!,
        'archived',
      );
      if (mounted) Navigator.of(context).pop(widget.transaction!.id);
    } on Exception {
      if (mounted) _showArchiveError();
    } on StateError {
      if (mounted) _showArchiveError();
    }
  }

  void _showArchiveError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transaksi belum berubah. Coba lagi.')),
    );
  }

  void _showError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transaksi belum tersimpan. Coba lagi.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.transaction == null ? 'Tambah transaksi' : 'Ubah transaksi',
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Pilih jenis transaksi terlebih dahulu.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              SegmentedButton<String>(
                emptySelectionAllowed: true,
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: 'income',
                    label: Text('Pemasukan'),
                    icon: Icon(Icons.add_circle_outline_rounded),
                  ),
                  ButtonSegment(
                    value: 'expense',
                    label: Text('Pengeluaran'),
                    icon: Icon(Icons.remove_circle_outline_rounded),
                  ),
                ],
                selected: _type == null ? const {} : {_type!},
                onSelectionChanged: (selection) {
                  setState(
                    () => _type = selection.isEmpty ? null : selection.single,
                  );
                },
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _chooseDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text('Tanggal: ${_formatDate(_date)}'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Keterangan *',
                  hintText: 'Contoh: Beli kopi',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Keterangan harus diisi.'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amount,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Nominal (Rupiah) *',
                  hintText: 'Contoh: 15000',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final amount = int.tryParse(value ?? '');
                  if (amount == null || amount <= 0) {
                    return 'Masukkan nominal lebih dari 0.';
                  }
                  return null;
                },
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
                label: Text(_saving ? 'Menyimpan…' : 'Simpan transaksi'),
              ),
              if (widget.transaction != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _archive,
                  icon: const Icon(Icons.archive_outlined),
                  label: const Text('Arsipkan transaksi'),
                ),
              ],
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
