import '../../core/database/app_database.dart';
import '../kas/kas_models.dart';
import '../kas/kas_report_formatter.dart';
import '../notes/note_models.dart';
import '../notes/notes_formatter.dart';
import '../payroll/payroll_models.dart';
import '../payroll/payroll_report_formatter.dart';
import '../poktan/poktan_models.dart';
import '../poktan/poktan_report_formatter.dart';

enum ArchiveItemKind {
  poktan,
  poktanReport,
  kasTransaction,
  payrollPeriod,
  note,
}

class ArchiveTrashItem {
  const ArchiveTrashItem({
    required this.kind,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.copyText,
    required this.updatedAt,
  });

  final ArchiveItemKind kind;
  final int id;
  final String title;
  final String subtitle;
  final String copyText;
  final String updatedAt;
}

class ArchiveTrashRepository {
  ArchiveTrashRepository({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  final AppDatabase _appDatabase;

  Future<List<ArchiveTrashItem>> getItems({required String state}) async {
    if (!const {'archived', 'trash'}.contains(state)) {
      throw ArgumentError.value(state, 'state');
    }

    final database = await _appDatabase.database;
    final items = <ArchiveTrashItem>[];

    final groups = await database.query(
      'poktan',
      where: 'record_state = ?',
      whereArgs: [state],
    );
    for (final row in groups) {
      final group = Poktan.fromMap(row);
      items.add(
        ArchiveTrashItem(
          kind: ArchiveItemKind.poktan,
          id: group.id!,
          title: 'Kelompok tani: ${group.name}',
          subtitle: _location(group.hamlet, group.village, group.district),
          copyText: PoktanReportFormatter.formatGroup(group),
          updatedAt: group.updatedAt ?? group.createdAt ?? '',
        ),
      );
    }

    final reports = await database.query(
      'poktan_reports',
      where: 'record_state = ?',
      whereArgs: [state],
    );
    for (final row in reports) {
      final report = PoktanReport.fromMap(row);
      items.add(
        ArchiveTrashItem(
          kind: ArchiveItemKind.poktanReport,
          id: report.id!,
          title: 'Distribusi: ${report.groupName}',
          subtitle: '${report.quantity} ${report.unit} · ${report.reportDate}',
          copyText: PoktanReportFormatter.format(report),
          updatedAt: row['updated_at'] as String,
        ),
      );
    }

    final transactions = await database.query(
      'kas_transactions',
      where: 'record_state = ?',
      whereArgs: [state],
    );
    for (final row in transactions) {
      final transaction = KasTransaction.fromMap(row);
      items.add(
        ArchiveTrashItem(
          kind: ArchiveItemKind.kasTransaction,
          id: transaction.id!,
          title: transaction.description,
          subtitle:
              '${transaction.isIncome ? 'Pemasukan' : 'Pengeluaran'} · '
              '${KasReportFormatter.formatRupiah(transaction.amount)} · '
              '${transaction.date}',
          copyText: KasReportFormatter.formatTransaction(transaction),
          updatedAt: row['updated_at'] as String,
        ),
      );
    }

    final periods = await database.query(
      'payroll_periods',
      where: 'record_state = ?',
      whereArgs: [state],
    );
    for (final row in periods) {
      final periodId = row['id'] as int;
      final workerRows = await database.query(
        'payroll_details',
        where: 'period_id = ?',
        whereArgs: [periodId],
        orderBy: 'position ASC',
      );
      final period = PayrollPeriod(
        id: periodId,
        startDate: row['start_date'] as String,
        endDate: row['end_date'] as String,
        workers: workerRows.map(PayrollWorker.fromMap).toList(growable: false),
        createdAt: row['created_at'] as String,
      );
      items.add(
        ArchiveTrashItem(
          kind: ArchiveItemKind.payrollPeriod,
          id: periodId,
          title: 'Rekap gaji manpower',
          subtitle: PayrollReportFormatter.formatPeriodRange(
            period.startDate,
            period.endDate,
          ),
          copyText: PayrollReportFormatter.format(period),
          updatedAt: row['updated_at'] as String,
        ),
      );
    }

    final notes = await database.query(
      'notes',
      where: 'record_state = ?',
      whereArgs: [state],
    );
    for (final row in notes) {
      final note = NoteRecord.fromMap(row);
      items.add(
        ArchiveTrashItem(
          kind: ArchiveItemKind.note,
          id: note.id!,
          title: note.title.isEmpty ? 'Catatan tanpa judul' : note.title,
          subtitle: note.body.replaceAll('\n', ' ').trim(),
          copyText: NotesFormatter.format(note),
          updatedAt: note.updatedAt ?? note.createdAt ?? '',
        ),
      );
    }

    items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return items;
  }

  Future<void> restore(ArchiveTrashItem item) async {
    final database = await _appDatabase.database;
    final changed = await database.update(
      _table(item.kind),
      {
        'record_state': 'active',
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ? AND record_state IN (?, ?)',
      whereArgs: [item.id, 'archived', 'trash'],
    );
    if (changed == 0) throw StateError('Catatan tidak ditemukan.');
  }

  Future<void> permanentlyDelete(ArchiveTrashItem item) async {
    final database = await _appDatabase.database;
    final changed = await database.delete(
      _table(item.kind),
      where: 'id = ? AND record_state = ?',
      whereArgs: [item.id, 'trash'],
    );
    if (changed == 0) {
      throw StateError('Hanya catatan di sampah yang bisa dihapus permanen.');
    }
  }

  String _table(ArchiveItemKind kind) {
    return switch (kind) {
      ArchiveItemKind.poktan => 'poktan',
      ArchiveItemKind.poktanReport => 'poktan_reports',
      ArchiveItemKind.kasTransaction => 'kas_transactions',
      ArchiveItemKind.payrollPeriod => 'payroll_periods',
      ArchiveItemKind.note => 'notes',
    };
  }

  String _location(String hamlet, String village, String district) {
    return [
      hamlet,
      village,
      district,
    ].where((part) => part.trim().isNotEmpty).join(', ');
  }
}
