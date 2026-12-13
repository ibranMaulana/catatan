import '../../core/database/app_database.dart';
import 'note_models.dart';

class NotesRepository {
  NotesRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  final AppDatabase _appDatabase;

  Future<List<NoteRecord>> getNotes({
    required String state,
    String query = '',
  }) async {
    if (!const {'active', 'archived'}.contains(state)) {
      throw ArgumentError.value(state, 'state');
    }

    final database = await _appDatabase.database;
    final trimmed = query.trim();
    final rows = await database.query(
      'notes',
      where: trimmed.isEmpty
          ? 'record_state = ?'
          : 'record_state = ? AND (title LIKE ? OR body LIKE ?)',
      whereArgs: trimmed.isEmpty
          ? [state]
          : [state, '%$trimmed%', '%$trimmed%'],
      orderBy: 'updated_at DESC, id DESC',
    );
    return rows.map(NoteRecord.fromMap).toList(growable: false);
  }

  Future<NoteRecord> getNote(int id) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) throw StateError('Catatan tidak ditemukan.');
    return NoteRecord.fromMap(rows.single);
  }

  Future<int> saveNote(NoteRecord note) async {
    if (note.title.trim().isEmpty && note.body.trim().isEmpty) {
      throw ArgumentError('Judul atau isi catatan harus diisi.');
    }
    final database = await _appDatabase.database;
    final now = DateTime.now().toUtc().toIso8601String();
    final values = <String, Object?>{
      'title': note.title.trim(),
      'body': note.body,
      'updated_at': now,
    };

    if (note.id == null) {
      return database.insert('notes', {
        ...values,
        'record_state': 'active',
        'created_at': now,
      });
    }

    final changed = await database.update(
      'notes',
      values,
      where: 'id = ? AND record_state != ?',
      whereArgs: [note.id, 'trash'],
    );
    if (changed == 0) throw StateError('Catatan tidak ditemukan.');
    return note.id!;
  }

  Future<void> setNoteState(int id, String state) async {
    if (!const {'active', 'archived', 'trash'}.contains(state)) {
      throw ArgumentError.value(state, 'state');
    }
    final database = await _appDatabase.database;
    final changed = await database.update(
      'notes',
      {
        'record_state': state,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ? AND record_state != ?',
      whereArgs: [id, 'trash'],
    );
    if (changed == 0) throw StateError('Catatan tidak ditemukan.');
  }
}
