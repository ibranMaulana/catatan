import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import 'note_detail_screen.dart';
import 'note_form_screen.dart';
import 'note_models.dart';
import 'notes_repository.dart';

class NotesListScreen extends StatefulWidget {
  const NotesListScreen({super.key, this.repository});

  final NotesRepository? repository;

  @override
  State<NotesListScreen> createState() => _NotesListScreenState();
}

class _NotesListScreenState extends State<NotesListScreen> {
  late final NotesRepository _repository;
  late Future<List<NoteRecord>> _notes;
  final _searchController = TextEditingController();
  bool _showArchived = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? NotesRepository();
    _notes = _loadNotes();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<NoteRecord>> _loadNotes() {
    return _repository.getNotes(
      state: _showArchived ? 'archived' : 'active',
      query: _searchController.text,
    );
  }

  void _reload() {
    setState(() {
      _notes = _loadNotes();
    });
  }

  Future<void> _addNote() async {
    await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (context) => NoteFormScreen(repository: _repository),
      ),
    );
    if (mounted) _reload();
  }

  Future<void> _openNote(NoteRecord note) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) =>
            NoteDetailScreen(noteId: note.id!, repository: _repository),
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Catatan bebas')),
      floatingActionButton: _showArchived
          ? null
          : FloatingActionButton.extended(
              onPressed: _addNote,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Catatan baru'),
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
                    _showArchived = selection.single;
                    _notes = _loadNotes();
                  });
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => _reload(),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: 'Cari catatan',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: () {
                            _searchController.clear();
                            _reload();
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<NoteRecord>>(
                future: _notes,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('Catatan tidak bisa dibuka. Coba lagi.'),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final notes = snapshot.data!;
                  if (notes.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Text(
                          _searchController.text.trim().isNotEmpty
                              ? 'Catatan tidak ditemukan. Coba kata lain.'
                              : _showArchived
                              ? 'Belum ada catatan di arsip.'
                              : 'Belum ada catatan. Tekan “Catatan baru” untuk mulai.',
                          style: Theme.of(context).textTheme.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 104),
                    itemCount: notes.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final note = notes[index];
                      final title = note.title.isEmpty
                          ? 'Catatan tanpa judul'
                          : note.title;
                      final preview = note.body.replaceAll('\n', ' ').trim();
                      return Card(
                        child: ListTile(
                          leading: const ExcludeSemantics(
                            child: Icon(
                              Icons.note_alt_outlined,
                              color: AppColors.primary,
                              size: 30,
                            ),
                          ),
                          title: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            preview.isEmpty
                                ? _formatDate(note.updatedAt)
                                : preview,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const ExcludeSemantics(
                            child: Icon(Icons.chevron_right_rounded, size: 28),
                          ),
                          onTap: () => _openNote(note),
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

  String _formatDate(String? value) {
    if (value == null) return '';
    final date = DateTime.parse(value);
    return '${date.day}/${date.month}/${date.year}';
  }
}
