import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_theme.dart';
import 'note_form_screen.dart';
import 'note_models.dart';
import 'notes_formatter.dart';
import 'notes_repository.dart';

class NoteDetailScreen extends StatefulWidget {
  const NoteDetailScreen({
    required this.noteId,
    required this.repository,
    super.key,
  });

  final int noteId;
  final NotesRepository repository;

  @override
  State<NoteDetailScreen> createState() => _NoteDetailScreenState();
}

class _NoteDetailScreenState extends State<NoteDetailScreen> {
  late Future<NoteRecord> _note;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _note = widget.repository.getNote(widget.noteId);
  }

  Future<void> _edit(NoteRecord note) async {
    await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (context) =>
            NoteFormScreen(repository: widget.repository, note: note),
      ),
    );
    if (mounted) setState(_reload);
  }

  Future<void> _copy(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Catatan disalin.')));
      }
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Catatan belum bisa disalin. Coba lagi.'),
          ),
        );
      }
    }
  }

  Future<void> _share(String text) async {
    try {
      final result = await SharePlus.instance.share(
        ShareParams(text: text, subject: 'Catatan'),
      );
      if (!mounted) return;
      final message = switch (result.status) {
        ShareResultStatus.success => 'Catatan siap dibagikan.',
        ShareResultStatus.dismissed => 'Berbagi dibatalkan.',
        ShareResultStatus.unavailable => 'Menu berbagi tidak tersedia.',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catatan belum bisa dibagikan.')),
        );
      }
    }
  }

  Future<void> _changeState(NoteRecord note, String state) async {
    final isTrash = state == 'trash';
    final restore = state == 'active';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          isTrash
              ? 'Pindahkan catatan ke sampah?'
              : restore
              ? 'Pulihkan catatan?'
              : 'Arsipkan catatan?',
        ),
        content: Text(
          isTrash
              ? 'Catatan bisa dipulihkan dari menu sampah.'
              : restore
              ? 'Catatan akan kembali ke daftar aktif.'
              : 'Catatan tetap tersimpan dan bisa dibuka dari arsip.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              isTrash
                  ? 'Pindahkan'
                  : restore
                  ? 'Pulihkan'
                  : 'Arsipkan',
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget.repository.setNoteState(note.id!, state);
      if (mounted) Navigator.of(context).pop();
    } on Exception {
      if (mounted) _showStateError();
    } on StateError {
      if (mounted) _showStateError();
    }
  }

  void _showStateError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Catatan belum berubah. Coba lagi.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan'),
        actions: [
          IconButton(
            tooltip: 'Ubah catatan',
            onPressed: () async {
              final note = await _note;
              if (mounted) await _edit(note);
            },
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: FutureBuilder<NoteRecord>(
        future: _note,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Catatan tidak bisa dibuka.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final note = snapshot.data!;
          final text = NotesFormatter.format(note);
          final isArchived = note.recordState == 'archived';
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              if (note.title.isNotEmpty) ...[
                Text(
                  note.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
              ],
              if (note.updatedAt != null)
                Text(
                  'Diperbarui ${_formatDate(note.updatedAt!)}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              if (note.body.isNotEmpty) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: SizedBox(
                      width: double.infinity,
                      child: SelectableText(
                        note.body,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ),
                ),
              ],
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
                onPressed: () =>
                    _changeState(note, isArchived ? 'active' : 'archived'),
                icon: Icon(
                  isArchived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                ),
                label: Text(
                  isArchived ? 'Pulihkan ke daftar aktif' : 'Arsipkan catatan',
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => _changeState(note, 'trash'),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.expense,
                ),
                label: const Text('Pindahkan ke sampah'),
              ),
            ],
          );
        },
      ),
    );
  }

  String _formatDate(String value) {
    final date = DateTime.parse(value).toLocal();
    return '${date.day}/${date.month}/${date.year}';
  }
}
