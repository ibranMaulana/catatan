import 'dart:io';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../../app/app_theme.dart';
import 'poktan_form_screen.dart';
import 'poktan_import_parser.dart';
import 'poktan_models.dart';
import 'poktan_report_formatter.dart';
import 'poktan_repository.dart';
import 'poktan_detail_screen.dart';

class PoktanListScreen extends StatefulWidget {
  const PoktanListScreen({super.key, this.repository});

  final PoktanRepository? repository;

  @override
  State<PoktanListScreen> createState() => _PoktanListScreenState();
}

class _PoktanListScreenState extends State<PoktanListScreen> {
  late final PoktanRepository _repository;
  late Future<List<Poktan>> _groups;
  final _searchController = TextEditingController();
  bool _showArchived = false;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? PoktanRepository();
    _groups = _loadGroups();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Poktan>> _loadGroups() {
    return _repository.getGroups(
      archived: _showArchived,
      query: _searchController.text,
    );
  }

  void _refresh() {
    setState(() {
      _groups = _loadGroups();
    });
  }

  Future<void> _addGroup() async {
    await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (context) => PoktanFormScreen(repository: _repository),
      ),
    );
    if (mounted) _refresh();
  }

  Future<void> _importGroups() async {
    PlatformFile? selection;
    try {
      selection = await FilePicker.pickFile(
        dialogTitle: 'Pilih file JSON atau teks data Poktan',
        type: FileType.custom,
        allowedExtensions: const ['json', 'txt'],
      );
    } on PlatformException {
      if (mounted) _showMessage('File JSON tidak bisa dibuka. Coba lagi.');
      return;
    }
    if (!mounted) return;
    if (selection == null) return;

    final Uint8List bytes;
    try {
      bytes = await selection.xFile.readAsBytes();
    } on PlatformException {
      if (mounted) {
        _showMessage('File tidak bisa dibaca. Coba pilih file JSON lain.');
      }
      return;
    } on FileSystemException {
      if (mounted) {
        _showMessage('File tidak bisa dibaca. Coba pilih file JSON lain.');
      }
      return;
    }
    if (!mounted) return;

    final List<Poktan> groups;
    try {
      groups = PoktanImportParser.parse(utf8.decode(bytes));
    } on FormatException catch (error) {
      if (mounted) _showMessage(error.message);
      return;
    }
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Impor data kelompok?'),
        content: Text(
          'File berisi ${groups.length} kelompok. Data akan masuk ke daftar '
          'aktif. Impor hanya bisa dilakukan saat daftar Poktan masih kosong. '
          'Jumlah distribusi tidak ikut diimpor.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Impor data'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _importing = true);
    try {
      final importedCount = await _repository.importInitialGroups(groups);
      if (!mounted) return;
      _showMessage('$importedCount kelompok berhasil diimpor.');
      _refresh();
    } on StateError catch (error) {
      if (mounted) _showMessage(error.message);
    } on DatabaseException {
      if (mounted) {
        _showMessage('Data belum berhasil diimpor. Data lama tetap aman.');
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openGroup(Poktan group) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) =>
            PoktanDetailScreen(groupId: group.id!, repository: _repository),
      ),
    );
    if (mounted) _refresh();
  }

  Future<void> _copyGroupReport(Poktan group) async {
    try {
      await Clipboard.setData(
        ClipboardData(text: PoktanReportFormatter.formatGroup(group)),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Format laporan kelompok disalin.')),
        );
      }
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Teks belum bisa disalin. Coba lagi.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Poktan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _importing ? null : _addGroup,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah kelompok'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('Aktif')),
                  ButtonSegment(value: true, label: Text('Arsip')),
                ],
                selected: {_showArchived},
                onSelectionChanged: (selection) {
                  setState(() {
                    _showArchived = selection.first;
                    _groups = _loadGroups();
                  });
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => _refresh(),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: 'Cari nama kelompok',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: () {
                            _searchController.clear();
                            _refresh();
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Poktan>>(
                future: _groups,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _LoadError(onRetry: _refresh);
                  }
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final groups = snapshot.data ?? const <Poktan>[];
                  if (groups.isEmpty) {
                    return _EmptyGroups(
                      archived: _showArchived,
                      searching: _searchController.text.trim().isNotEmpty,
                      onImport: _importing ? null : _importGroups,
                      importing: _importing,
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 104),
                    itemCount: groups.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final group = groups[index];
                      final location = [
                        group.village,
                        group.district,
                        group.regency,
                      ].where((part) => part.isNotEmpty).join(', ');
                      return Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              leading: const ExcludeSemantics(
                                child: Icon(
                                  Icons.groups_outlined,
                                  color: AppColors.primary,
                                  size: 30,
                                ),
                              ),
                              title: Text(group.name),
                              subtitle: Text(
                                location.isEmpty
                                    ? 'Alamat belum diisi'
                                    : location,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: const ExcludeSemantics(
                                child: Icon(
                                  Icons.chevron_right_rounded,
                                  size: 28,
                                ),
                              ),
                              onTap: () => _openGroup(group),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                              child: OutlinedButton.icon(
                                onPressed: () => _copyGroupReport(group),
                                icon: const Icon(Icons.copy_rounded),
                                label: const Text('Salin teks'),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyGroups extends StatelessWidget {
  const _EmptyGroups({
    required this.archived,
    required this.searching,
    required this.onImport,
    required this.importing,
  });

  final bool archived;
  final bool searching;
  final VoidCallback? onImport;
  final bool importing;

  @override
  Widget build(BuildContext context) {
    final isInitialEmpty = !archived && !searching;
    final message = searching
        ? 'Kelompok tidak ditemukan. Coba kata lain.'
        : archived
        ? 'Belum ada kelompok yang diarsipkan.'
        : 'Belum ada kelompok tani. Impor data awal atau tambah kelompok.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            if (isInitialEmpty) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onImport,
                icon: importing
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.file_upload_outlined),
                label: Text(
                  importing ? 'Sedang mengimpor…' : 'Impor data JSON',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Daftar kelompok tidak bisa dibuka.',
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
