import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../backup/backup_restore_screen.dart';
import 'archive_trash_repository.dart';

class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({super.key, this.repository});

  final ArchiveTrashRepository? repository;

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  late final ArchiveTrashRepository _repository;
  late Future<List<ArchiveTrashItem>> _items;
  bool _showTrash = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ArchiveTrashRepository();
    _items = _loadItems();
  }

  Future<List<ArchiveTrashItem>> _loadItems() {
    return _repository.getItems(state: _showTrash ? 'trash' : 'archived');
  }

  void _reload() {
    setState(() {
      _items = _loadItems();
    });
  }

  Future<void> _copy(ArchiveTrashItem item) async {
    try {
      await Clipboard.setData(ClipboardData(text: item.copyText));
      if (mounted) _showMessage('Teks disalin.');
    } on PlatformException {
      if (mounted) _showMessage('Teks belum bisa disalin. Coba lagi.');
    }
  }

  Future<void> _restore(ArchiveTrashItem item) async {
    try {
      await _repository.restore(item);
      if (!mounted) return;
      _showMessage('Catatan dipulihkan ke daftar aktif.');
      _reload();
    } on Exception {
      if (mounted) _showMessage('Catatan belum bisa dipulihkan. Coba lagi.');
    } on StateError {
      if (mounted) _showMessage('Catatan belum bisa dipulihkan. Coba lagi.');
    }
  }

  Future<void> _deletePermanently(ArchiveTrashItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus catatan selamanya?'),
        content: const Text(
          'Data yang dihapus selamanya tidak bisa dipulihkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus selamanya'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _repository.permanentlyDelete(item);
      if (!mounted) return;
      _showMessage('Catatan dihapus selamanya.');
      _reload();
    } on Exception {
      if (mounted) _showMessage('Catatan belum bisa dihapus. Coba lagi.');
    } on StateError {
      if (mounted) _showMessage('Catatan belum bisa dihapus. Coba lagi.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Arsip dan sampah'),
        actions: [
          IconButton(
            tooltip: 'Backup dan pemulihan',
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (context) => const BackupRestoreScreen(),
              ),
            ),
            icon: const Icon(Icons.backup_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('Arsip')),
                  ButtonSegment(value: true, label: Text('Sampah')),
                ],
                selected: {_showTrash},
                onSelectionChanged: (selection) {
                  setState(() {
                    _showTrash = selection.single;
                    _items = _loadItems();
                  });
                },
              ),
            ),
            Expanded(
              child: FutureBuilder<List<ArchiveTrashItem>>(
                future: _items,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('Daftar tidak bisa dibuka. Coba lagi.'),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final items = snapshot.data!;
                  if (items.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Text(
                          _showTrash
                              ? 'Sampah masih kosong.'
                              : 'Belum ada catatan di arsip.',
                          style: Theme.of(context).textTheme.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: items.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) => _ArchiveItemCard(
                      item: items[index],
                      isInTrash: _showTrash,
                      onCopy: () => _copy(items[index]),
                      onRestore: () => _restore(items[index]),
                      onDelete: _showTrash
                          ? () => _deletePermanently(items[index])
                          : null,
                    ),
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

class _ArchiveItemCard extends StatelessWidget {
  const _ArchiveItemCard({
    required this.item,
    required this.isInTrash,
    required this.onCopy,
    required this.onRestore,
    this.onDelete,
  });

  final ArchiveTrashItem item;
  final bool isInTrash;
  final VoidCallback onCopy;
  final VoidCallback onRestore;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.title, style: Theme.of(context).textTheme.titleMedium),
            if (item.subtitle.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                item.subtitle,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onCopy,
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Salin teks'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onRestore,
                icon: const Icon(Icons.restore_rounded),
                label: const Text('Pulihkan'),
              ),
            ),
            if (isInTrash) ...[
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_forever_outlined),
                  label: const Text('Hapus selamanya'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.expense,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
