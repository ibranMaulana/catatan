import 'note_models.dart';

abstract final class NotesFormatter {
  static String format(NoteRecord note) {
    final title = note.title.trim();
    if (title.isEmpty) return note.body;
    if (note.body.isEmpty) return title;
    return '$title\n\n${note.body}';
  }
}
