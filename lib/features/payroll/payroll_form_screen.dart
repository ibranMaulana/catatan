import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'payroll_models.dart';
import 'payroll_report_formatter.dart';
import 'payroll_repository.dart';

class PayrollFormScreen extends StatefulWidget {
  const PayrollFormScreen({required this.repository, this.periodId, super.key});

  final PayrollRepository repository;
  final int? periodId;

  @override
  State<PayrollFormScreen> createState() => _PayrollFormScreenState();
}

class _PayrollFormScreenState extends State<PayrollFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final List<_WorkerFields> _workers = [];
  late DateTime _startDate;
  late DateTime _endDate;
  bool _loading = true;
  bool _saving = false;
  String? _loadError;
  String? _workerLoadMessage;

  bool get _isEditing => widget.periodId != null;

  @override
  void initState() {
    super.initState();
    final defaultPeriod = PayrollPeriodRange.forDate(DateTime.now());
    _startDate = defaultPeriod.startDate;
    _endDate = defaultPeriod.endDate;
    if (_isEditing) {
      _loadPeriod();
    } else {
      _loadPreviousWorkers();
    }
  }

  Future<void> _loadPeriod() async {
    try {
      final period = await widget.repository.getPeriod(widget.periodId!);
      if (!mounted) return;
      setState(() {
        _startDate = DateTime.parse(period.startDate);
        _endDate = DateTime.parse(period.endDate);
        for (final worker in period.workers) {
          _addWorker(
            worker.name,
            worker.workDays,
            worker.workHours,
            worker.wageAmount,
          );
        }
        _loading = false;
      });
    } on Exception {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = 'Rekap tidak bisa dibuka.';
        });
      }
    } on StateError {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = 'Rekap tidak bisa dibuka.';
        });
      }
    }
  }

  Future<void> _loadPreviousWorkers() async {
    try {
      final names = await widget.repository.getPreviousWorkerNames(
        beforeDate: _startDate,
      );
      if (!mounted) return;
      setState(() {
        if (names.isEmpty) {
          _addWorker();
          _workerLoadMessage =
              'Belum ada rekap sebelumnya. Masukkan nama petugas.';
        } else {
          for (final name in names) {
            _addWorker(name);
          }
          _workerLoadMessage =
              'Nama disalin dari rekap terakhir. Isi hari, jam, dan upah baru.';
        }
        _loading = false;
      });
    } on Exception {
      _showWorkerLoadFallback();
    } on StateError {
      _showWorkerLoadFallback();
    }
  }

  void _showWorkerLoadFallback() {
    if (!mounted) return;
    setState(() {
      _addWorker();
      _workerLoadMessage =
          'Nama sebelumnya tidak bisa dimuat. Masukkan nama petugas manual.';
      _loading = false;
    });
  }

  void _addWorker([
    String name = '',
    int? workDays,
    int? workHours,
    int? wageAmount,
  ]) {
    _workers.add(
      _WorkerFields(
        name: name,
        workDays: workDays,
        workHours: workHours,
        wageAmount: wageAmount,
        onChanged: () => setState(() {}),
      ),
    );
  }

  void _removeWorker(int index) {
    setState(() {
      _workers.removeAt(index).dispose();
    });
  }

  @override
  void dispose() {
    for (final worker in _workers) {
      worker.dispose();
    }
    super.dispose();
  }

  Future<void> _chooseDate({required bool isEnd}) async {
    final current = isEnd ? _endDate : _startDate;
    final selected = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: isEnd ? _startDate : DateTime(2000),
      lastDate: DateTime(2100),
      helpText: isEnd ? 'Pilih tanggal selesai' : 'Pilih tanggal mulai',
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
    });
  }

  Future<bool> _confirmDuplicate() async {
    final duplicate = await widget.repository.hasDuplicatePeriod(
      startDate: _startDate,
      endDate: _endDate,
      excludeId: widget.periodId,
    );
    if (!duplicate || !mounted) return true;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Periode ini sudah ada'),
            content: const Text(
              'Rekap lama tidak akan diubah. Tetap buat rekap baru untuk tanggal ini?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Buat rekap baru'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_workers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan setidaknya satu petugas.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      if (!await _confirmDuplicate() || !mounted) {
        if (mounted) setState(() => _saving = false);
        return;
      }
      final id = await widget.repository.savePeriod(
        id: widget.periodId,
        startDate: _startDate,
        endDate: _endDate,
        workers: _workers.map((worker) => worker.toModel()).toList(),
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
      const SnackBar(content: Text('Rekap belum tersimpan. Periksa isian.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Rekap gaji')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Rekap gaji')),
        body: Center(child: Text(_loadError!)),
      );
    }

    final total = _workers.fold<int>(
      0,
      (sum, worker) => sum + (int.tryParse(worker.wage.text) ?? 0),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Ubah rekap gaji' : 'Rekap gaji baru'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Text(
              _isEditing
                  ? 'Periksa tanggal dan data petugas pada rekap ini.'
                  : 'Periode otomatis Senin–Sabtu. Siapkan rekap paling lambat '
                        'Jumat untuk gajian Sabtu.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _chooseDate(isEnd: false),
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text('Mulai: ${_formatDate(_startDate)}'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _chooseDate(isEnd: true),
              icon: const Icon(Icons.event_outlined),
              label: Text('Selesai: ${_formatDate(_endDate)}'),
            ),
            if (!_isEditing && _workerLoadMessage != null) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _workerLoadMessage!,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text(
              'Daftar petugas',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            for (var index = 0; index < _workers.length; index++)
              _WorkerCard(
                index: index,
                fields: _workers[index],
                onRemove: _workers.length == 1
                    ? null
                    : () => _removeWorker(index),
              ),
            OutlinedButton.icon(
              onPressed: () {
                setState(() => _addWorker());
              },
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Tambah petugas'),
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Total upah: ${PayrollReportFormatter.formatAmount(total)}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Menyimpan…' : 'Simpan rekap'),
            ),
          ],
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

class _WorkerFields {
  _WorkerFields({
    String name = '',
    int? workDays,
    int? workHours,
    int? wageAmount,
    required this.onChanged,
  }) : name = TextEditingController(text: name),
       days = TextEditingController(text: workDays?.toString() ?? ''),
       hours = TextEditingController(text: workHours?.toString() ?? ''),
       wage = TextEditingController(text: wageAmount?.toString() ?? '');

  final TextEditingController name;
  final TextEditingController days;
  final TextEditingController hours;
  final TextEditingController wage;
  final VoidCallback onChanged;

  PayrollWorker toModel() => PayrollWorker(
    name: name.text,
    workDays: int.tryParse(days.text),
    workHours: int.tryParse(hours.text),
    wageAmount: int.tryParse(wage.text),
  );

  void dispose() {
    name.dispose();
    days.dispose();
    hours.dispose();
    wage.dispose();
  }
}

class _WorkerCard extends StatelessWidget {
  const _WorkerCard({
    required this.index,
    required this.fields,
    required this.onRemove,
  });

  final int index;
  final _WorkerFields fields;
  final VoidCallback? onRemove;

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Petugas ${index + 1}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (onRemove != null)
                  IconButton(
                    tooltip: 'Hapus petugas ini',
                    onPressed: onRemove,
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: fields.name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: _decoration('Nama petugas *'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nama harus diisi.'
                  : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: fields.days,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.next,
                    decoration: _decoration('Hari kerja *'),
                    validator: _validateNumber,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: fields.hours,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.next,
                    decoration: _decoration('Jam kerja *'),
                    validator: _validateNumber,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: fields.wage,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: _decoration('Upah (Rupiah) *'),
              validator: _validateNumber,
              onChanged: (_) => fields.onChanged(),
            ),
          ],
        ),
      ),
    );
  }

  String? _validateNumber(String? value) {
    return int.tryParse(value ?? '') == null ? 'Isi dengan angka.' : null;
  }
}
