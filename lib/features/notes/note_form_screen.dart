import 'package:material_ui/material_ui.dart';

import 'note_models.dart';
import 'notes_repository.dart';

class NoteFormScreen extends StatefulWidget {
  const NoteFormScreen({required this.repository, this.note, super.key});

  final NotesRepository repository;
  final NoteRecord? note;

  @override
  State<NoteFormScreen> createState() => _NoteFormScreenState();
}

class _NoteFormScreenState extends State<NoteFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _body;
  final _dirtyState = ValueNotifier<bool>(false);
  bool _saving = false;
  bool _allowPop = false;

  bool get _dirty =>
      _title.text != (widget.note?.title ?? '') ||
      _body.text != (widget.note?.body ?? '');

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.note?.title ?? '');
    _body = TextEditingController(text: widget.note?.body ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _dirtyState.dispose();
    super.dispose();
  }

  void _updateDirty() {
    final dirty = _dirty;
    if (_dirtyState.value != dirty) _dirtyState.value = dirty;
  }

  Future<void> _handleBack(bool didPop, Object? result) async {
    if (didPop || !_dirty || _allowPop) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Buang perubahan?'),
        content: const Text('Perubahan yang belum disimpan akan hilang.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tetap di sini'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Buang perubahan'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      setState(() => _allowPop = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_title.text.trim().isEmpty && _body.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi judul atau isi catatan dulu.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final id = await widget.repository.saveNote(
        NoteRecord(
          id: widget.note?.id,
          title: _title.text,
          body: _body.text,
          recordState: widget.note?.recordState ?? 'active',
        ),
      );
      if (mounted) {
        setState(() => _allowPop = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.of(context).pop(id);
        });
      }
    } on Exception {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catatan belum tersimpan. Coba lagi.')),
        );
      }
    } on StateError {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catatan belum tersimpan. Coba lagi.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _dirtyState,
      builder: (context, isDirty, _) => PopScope(
        canPop: !isDirty || _allowPop,
        onPopInvokedWithResult: _handleBack,
        child: Scaffold(
          appBar: AppBar(
            title: Text(widget.note == null ? 'Catatan baru' : 'Ubah catatan'),
          ),
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      children: [
                        TextFormField(
                          controller: _title,
                          onChanged: (_) => _updateDirty(),
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Judul catatan',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _body,
                          onChanged: (_) => _updateDirty(),
                          minLines: 12,
                          maxLines: null,
                          keyboardType: TextInputType.multiline,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Isi catatan',
                            hintText: 'Tulis hal yang ingin disimpan…',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(_saving ? 'Menyimpan…' : 'Simpan catatan'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
