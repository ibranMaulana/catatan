import '../../core/database/app_database.dart';
import 'poktan_models.dart';

class PoktanRepository {
  PoktanRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  final AppDatabase _appDatabase;

  Future<List<Poktan>> getGroups({
    required bool archived,
    String query = '',
  }) async {
    final database = await _appDatabase.database;
    final state = archived ? 'archived' : 'active';
    final trimmedQuery = query.trim();
    final rows = await database.query(
      'poktan',
      where: trimmedQuery.isEmpty
          ? 'record_state = ?'
          : 'record_state = ? AND name LIKE ?',
      whereArgs: trimmedQuery.isEmpty ? [state] : [state, '%$trimmedQuery%'],
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(Poktan.fromMap).toList(growable: false);
  }

  Future<Poktan> getGroup(int id) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'poktan',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw StateError('Kelompok tani tidak ditemukan.');
    }
    return Poktan.fromMap(rows.single);
  }

  Future<int> saveGroup(Poktan group) async {
    final database = await _appDatabase.database;
    final now = DateTime.now().toUtc().toIso8601String();
    final values = <String, Object?>{
      'name': group.name.trim(),
      'hamlet': group.hamlet.trim(),
      'village': group.village.trim(),
      'district': group.district.trim(),
      'regency': group.regency.trim(),
      'contact_name': group.contactName.trim(),
      'phone': group.phone.trim(),
      'delivery_location': group.deliveryLocation.trim(),
      'description': group.description.trim(),
      'updated_at': now,
    };

    if (group.id == null) {
      return database.insert('poktan', {...values, 'created_at': now});
    }

    final changed = await database.update(
      'poktan',
      values,
      where: 'id = ?',
      whereArgs: [group.id],
    );
    if (changed == 0) {
      throw StateError('Kelompok tani tidak ditemukan.');
    }
    return group.id!;
  }

  Future<void> setGroupState(int id, String state) async {
    if (!const {'active', 'archived', 'trash'}.contains(state)) {
      throw ArgumentError.value(state, 'state', 'Status kelompok tidak valid.');
    }
    final database = await _appDatabase.database;
    final changed = await database.update(
      'poktan',
      {
        'record_state': state,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    if (changed == 0) {
      throw StateError('Kelompok tani tidak ditemukan.');
    }
  }

  Future<List<PoktanReport>> getReports(int groupId) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'poktan_reports',
      where: 'poktan_id = ? AND record_state = ?',
      whereArgs: [groupId, 'active'],
      orderBy: 'report_date DESC, id DESC',
    );
    return rows.map(PoktanReport.fromMap).toList(growable: false);
  }

  Future<int> addReport({
    required int groupId,
    required DateTime date,
    required int quantity,
    required String unit,
    required String deliveryLocation,
    required String additionalNote,
  }) async {
    final database = await _appDatabase.database;
    return database.transaction((transaction) async {
      final groups = await transaction.query(
        'poktan',
        where: 'id = ? AND record_state = ?',
        whereArgs: [groupId, 'active'],
        limit: 1,
      );
      if (groups.isEmpty) {
        throw StateError('Kelompok aktif tidak ditemukan.');
      }

      final group = Poktan.fromMap(groups.single);
      final now = DateTime.now().toUtc().toIso8601String();
      return transaction.insert('poktan_reports', {
        'poktan_id': groupId,
        'report_date': _dateOnly(date),
        'quantity': quantity,
        'unit': unit.trim(),
        'delivery_location': deliveryLocation.trim(),
        'additional_note': additionalNote.trim(),
        'group_name_snapshot': group.name,
        'hamlet_snapshot': group.hamlet,
        'village_snapshot': group.village,
        'district_snapshot': group.district,
        'regency_snapshot': group.regency,
        'contact_name_snapshot': group.contactName,
        'phone_snapshot': group.phone,
        'created_at': now,
        'updated_at': now,
      });
    });
  }

  Future<PoktanReport> getReport(int id) async {
    final database = await _appDatabase.database;
    final rows = await database.query(
      'poktan_reports',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw StateError('Laporan distribusi tidak ditemukan.');
    }
    return PoktanReport.fromMap(rows.single);
  }

  Future<void> setReportState(int id, String state) async {
    if (!const {'active', 'archived', 'trash'}.contains(state)) {
      throw ArgumentError.value(state, 'state');
    }
    final database = await _appDatabase.database;
    final changed = await database.update(
      'poktan_reports',
      {
        'record_state': state,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ? AND record_state != ?',
      whereArgs: [id, 'trash'],
    );
    if (changed == 0) throw StateError('Laporan distribusi tidak ditemukan.');
  }

  String _dateOnly(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
