import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../app/app_theme.dart';
import '../features/kas/kas_models.dart';
import '../features/kas/kas_report_formatter.dart';
import '../features/notes/note_models.dart';
import '../features/notes/notes_formatter.dart';
import '../features/payroll/payroll_models.dart';
import '../features/payroll/payroll_report_formatter.dart';
import '../features/poktan/poktan_models.dart';
import '../features/poktan/poktan_report_formatter.dart';

class WebPreviewApp extends StatelessWidget {
  const WebPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Catatan — Preview Web',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const _WebPreviewShell(),
    );
  }
}

enum _PreviewSection {
  home('Beranda', 'Mulai dari menu yang ingin dicoba.', Icons.home_outlined),
  poktan(
    'Poktan',
    'Kelompok tani dan laporan distribusi',
    Icons.groups_outlined,
  ),
  kas(
    'Kas',
    'Pemasukan dan pengeluaran',
    Icons.account_balance_wallet_outlined,
  ),
  payroll('Gaji mingguan', 'Rekap gaji petugas', Icons.payments_outlined),
  notes(
    'Catatan bebas',
    'Catat hal penting sehari-hari',
    Icons.edit_note_rounded,
  ),
  archive(
    'Arsip dan sampah',
    'Pulihkan atau salin catatan lama',
    Icons.folder_open_outlined,
  ),
  backup(
    'Backup dan pemulihan',
    'Lihat alur pengelolaan data',
    Icons.backup_outlined,
  );

  const _PreviewSection(this.title, this.subtitle, this.icon);

  final String title;
  final String subtitle;
  final IconData icon;
}

enum _EntryKind { group, transaction, payroll, note }

class _DemoEntry {
  _DemoEntry({
    required this.id,
    required this.section,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.copyText,
    required this.payload,
    this.state = 'active',
  });

  final String id;
  final _PreviewSection section;
  final _EntryKind kind;
  String title;
  String subtitle;
  String copyText;
  Object payload;
  String state;
}

class _PreviewPayrollWorkerFields {
  _PreviewPayrollWorkerFields({
    String name = '',
    int? workDays,
    int? workHours,
    int? wageAmount,
  }) : name = TextEditingController(text: name),
       days = TextEditingController(text: workDays?.toString() ?? ''),
       hours = TextEditingController(text: workHours?.toString() ?? ''),
       wage = TextEditingController(text: wageAmount?.toString() ?? '');

  final TextEditingController name;
  final TextEditingController days;
  final TextEditingController hours;
  final TextEditingController wage;

  void dispose() {
    name.dispose();
    days.dispose();
    hours.dispose();
    wage.dispose();
  }
}

class _WebPreviewShell extends StatefulWidget {
  const _WebPreviewShell();

  @override
  State<_WebPreviewShell> createState() => _WebPreviewShellState();
}

class _WebPreviewShellState extends State<_WebPreviewShell> {
  static const _mainSections = [
    _PreviewSection.home,
    _PreviewSection.poktan,
    _PreviewSection.kas,
    _PreviewSection.payroll,
    _PreviewSection.notes,
    _PreviewSection.archive,
    _PreviewSection.backup,
  ];

  final _searchController = TextEditingController();
  final List<_DemoEntry> _entries = [];
  _PreviewSection _section = _PreviewSection.home;
  bool _showTrash = false;
  int _nextId = 20;

  @override
  void initState() {
    super.initState();
    _seedPreviewData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _seedPreviewData() {
    final group = _sampleGroup();
    final workers = [
      const PayrollWorker(
        name: 'Sutanto Adhi',
        workDays: 6,
        workHours: 48,
        wageAmount: 690000,
      ),
      const PayrollWorker(
        name: 'Ardiansyah',
        workDays: 6,
        workHours: 48,
        wageAmount: 540000,
      ),
      const PayrollWorker(
        name: 'Buadi Efendi',
        workDays: 6,
        workHours: 48,
        wageAmount: 540000,
      ),
      const PayrollWorker(
        name: 'Mustofa',
        workDays: 5,
        workHours: 40,
        wageAmount: 450000,
      ),
    ];
    final currentPeriod = PayrollPeriodRange.forDate(DateTime.now());
    final previousPeriod = PayrollPeriodRange(
      startDate: currentPeriod.startDate.subtract(const Duration(days: 7)),
      endDate: currentPeriod.endDate.subtract(const Duration(days: 7)),
    );
    final period = PayrollPeriod(
      id: 1,
      startDate: _dateKey(previousPeriod.startDate),
      endDate: _dateKey(previousPeriod.endDate),
      workers: workers,
      createdAt: '${_dateKey(previousPeriod.endDate)}T10:00:00.000Z',
    );
    final cashTransactions = [
      const KasTransaction(
        id: 1,
        date: '2026-12-12',
        type: 'expense',
        description: 'Beli kopi',
        amount: 15000,
      ),
      const KasTransaction(
        id: 2,
        date: '2026-12-12',
        type: 'expense',
        description: 'Beli gula',
        amount: 9000,
      ),
      const KasTransaction(
        id: 3,
        date: '2026-12-12',
        type: 'expense',
        description: 'Beli bensin motor',
        amount: 20000,
      ),
    ];
    final notes = [
      const NoteRecord(
        id: 1,
        title: 'Belanja minggu ini',
        body: 'Beras, gula, kopi, dan minyak goreng.',
      ),
      const NoteRecord(
        id: 2,
        title: 'Nomor penting',
        body: 'Pak Poniman: +62 857-9085-6870',
      ),
      const NoteRecord(
        id: 3,
        title: 'Catatan lama',
        body: 'Jadwal kumpul kelompok tani.',
        recordState: 'archived',
      ),
      const NoteRecord(
        id: 4,
        title: 'Catatan yang dihapus',
        body: 'Bisa dipulihkan dari sampah.',
        recordState: 'trash',
      ),
    ];

    _entries.addAll([
      _DemoEntry(
        id: 'group-1',
        section: _PreviewSection.poktan,
        kind: _EntryKind.group,
        title: group.name,
        subtitle: 'Dusun ${group.hamlet}, Desa ${group.village}',
        copyText: PoktanReportFormatter.formatGroup(group),
        payload: group,
      ),
      for (final transaction in cashTransactions)
        _DemoEntry(
          id: 'cash-${transaction.id}',
          section: _PreviewSection.kas,
          kind: _EntryKind.transaction,
          title: transaction.description,
          subtitle:
              'Pengeluaran · ${KasReportFormatter.formatRupiah(transaction.amount)}',
          copyText: KasReportFormatter.formatTransaction(transaction),
          payload: transaction,
        ),
      _DemoEntry(
        id: 'payroll-1',
        section: _PreviewSection.payroll,
        kind: _EntryKind.payroll,
        title: 'Rekap gaji manpower',
        subtitle: PayrollReportFormatter.formatPeriodRange(
          period.startDate,
          period.endDate,
        ),
        copyText: PayrollReportFormatter.format(period),
        payload: period,
      ),
      for (final note in notes)
        _DemoEntry(
          id: 'note-${note.id}',
          section: _PreviewSection.notes,
          kind: _EntryKind.note,
          title: note.title,
          subtitle: note.body,
          copyText: NotesFormatter.format(note),
          payload: note,
          state: note.recordState,
        ),
    ]);
  }

  Poktan _sampleGroup() {
    return const Poktan(
      id: 1,
      name: 'Gema Ripah',
      hamlet: 'Mlaten',
      village: 'Plintahan',
      district: 'Pandaan',
      regency: 'Pasuruan',
      contactName: 'Bpk. Poniman',
      phone: '+62 857-9085-6870',
      deliveryLocation:
          'Area perkebunan belakang pasar dusun Mlaten - Plintahan',
    );
  }

  int get _cashBalance {
    final transactions = _entries
        .where(
          (entry) =>
              entry.kind == _EntryKind.transaction && entry.state != 'trash',
        )
        .map((entry) => entry.payload as KasTransaction);
    return 64000 +
        transactions.fold<int>(
          0,
          (balance, transaction) =>
              balance +
              (transaction.isIncome ? transaction.amount : -transaction.amount),
        );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wideLayout = constraints.maxWidth >= 820;
        if (wideLayout) {
          return Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  SizedBox(width: 252, child: _navigationSidebar()),
                  const VerticalDivider(width: 1),
                  Expanded(child: _mainContent(isMobile: false)),
                ],
              ),
            ),
          );
        }
        return Scaffold(body: SafeArea(child: _mainContent(isMobile: true)));
      },
    );
  }

  Widget _navigationSidebar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 16, 20),
          child: Row(
            children: [
              const ExcludeSemantics(
                child: Icon(
                  Icons.sticky_note_2_outlined,
                  color: AppColors.primary,
                  size: 32,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Catatan',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
            'Preview web',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            children: [
              for (final section in _mainSections)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: ListTile(
                    selected: _section == section,
                    selectedColor: AppColors.primary,
                    selectedTileColor: AppColors.primary.withValues(alpha: .08),
                    leading: Icon(section.icon),
                    title: Text(section.title),
                    onTap: () => _selectSection(section),
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Data contoh hanya ada selama halaman ini terbuka.',
            style: TextStyle(color: AppColors.secondaryText, fontSize: 14),
          ),
        ),
      ],
    );
  }

  Widget _mainContent({required bool isMobile}) {
    return Column(
      children: [
        if (isMobile) _mobileHeader(),
        _demoBanner(),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: _sectionContent(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _mobileHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      child: Row(
        children: [
          if (_section != _PreviewSection.home)
            IconButton(
              tooltip: 'Kembali ke beranda',
              onPressed: () => _selectSection(_PreviewSection.home),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          Expanded(
            child: Text(
              'Catatan',
              style: Theme.of(context).textTheme.titleLarge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton.icon(
            onPressed: _openMobileMenu,
            icon: const Icon(Icons.menu_rounded),
            label: const Text('Menu'),
          ),
        ],
      ),
    );
  }

  Widget _demoBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: .22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Mode demo. Coba menu dan formulir; perubahan hanya sementara '
              'di browser dan tidak mengubah data Android.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionContent() {
    return KeyedSubtree(
      key: ValueKey(_section),
      child: switch (_section) {
        _PreviewSection.home => _homePage(),
        _PreviewSection.poktan => _poktanPage(),
        _PreviewSection.kas => _kasPage(),
        _PreviewSection.payroll => _payrollPage(),
        _PreviewSection.notes => _notesPage(),
        _PreviewSection.archive => _archivePage(),
        _PreviewSection.backup => _backupPage(),
      },
    );
  }

  String _dateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  List<PayrollWorker> _previousPayrollWorkers(DateTime beforeDate) {
    final cutoff = _dateKey(beforeDate);
    PayrollPeriod? previous;
    for (final entry in _entries) {
      if (entry.kind != _EntryKind.payroll || entry.state == 'trash') continue;
      final period = entry.payload as PayrollPeriod;
      if (period.endDate.compareTo(cutoff) <= 0 &&
          (previous == null ||
              period.endDate.compareTo(previous.endDate) > 0)) {
        previous = period;
      }
    }
    return previous?.workers ?? const [];
  }

  Widget _homePage() {
    final sections = _mainSections
        .where((section) => section != _PreviewSection.home)
        .toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720 ? 2 : 1;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Text(
              'Mau mencoba bagian apa?',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Pilih menu, lalu coba tambah, buka, atau salin catatan contoh.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            GridView.count(
              crossAxisCount: columns,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: columns == 1 ? 3.2 : 2.8,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final section in sections)
                  _PreviewMenuCard(
                    section: section,
                    onTap: () => _selectSection(section),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Text(
                  'Contoh yang bisa dicoba: buat laporan distribusi Poktan, '
                  'catat transaksi kas, buat rekap gaji, dan simpan catatan bebas.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _poktanPage() {
    final groups = _activeEntries(_PreviewSection.poktan)
        .where((entry) => entry.kind == _EntryKind.group)
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        _PageIntro(
          title: 'Kelompok tani',
          description: 'Data kelompok bisa dipakai berulang untuk laporan.',
        ),
        FilledButton.icon(
          onPressed: () => _editGroup(),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Tambah kelompok'),
        ),
        const SizedBox(height: 24),
        _SectionHeading(title: 'Daftar kelompok', count: groups.length),
        if (groups.isEmpty)
          const _EmptyPreview(text: 'Belum ada kelompok tani.')
        else
          for (final entry in groups) _entryCard(entry),
      ],
    );
  }

  Widget _kasPage() {
    final transactions = _activeEntries(_PreviewSection.kas)
        .where((entry) => entry.kind == _EntryKind.transaction)
        .toList();
    final income = transactions
        .map((entry) => entry.payload as KasTransaction)
        .where((transaction) => transaction.isIncome)
        .fold<int>(0, (total, transaction) => total + transaction.amount);
    final expense = transactions
        .map((entry) => entry.payload as KasTransaction)
        .where((transaction) => !transaction.isIncome)
        .fold<int>(0, (total, transaction) => total + transaction.amount);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        _PageIntro(
          title: 'Buku kas',
          description: 'Saldo contoh dihitung dari transaksi yang terlihat.',
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Saldo sekarang',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  KasReportFormatter.formatRupiah(_cashBalance),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  'Pemasukan ${KasReportFormatter.formatRupiah(income)}'
                  '    Pengeluaran ${KasReportFormatter.formatRupiah(expense)}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => _editTransaction(defaultType: 'income'),
          icon: const Icon(Icons.add_circle_outline_rounded),
          label: const Text('Tambah pemasukan'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _editTransaction(defaultType: 'expense'),
          icon: const Icon(Icons.remove_circle_outline_rounded),
          label: const Text('Tambah pengeluaran'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _showCashReport,
          icon: const Icon(Icons.receipt_long_outlined),
          label: const Text('Lihat laporan kas'),
        ),
        const SizedBox(height: 24),
        _SectionHeading(title: 'Transaksi contoh', count: transactions.length),
        if (transactions.isEmpty)
          const _EmptyPreview(text: 'Belum ada transaksi.')
        else
          for (final entry in transactions) _entryCard(entry),
      ],
    );
  }

  Widget _payrollPage() {
    final periods = _activeEntries(_PreviewSection.payroll)
        .where((entry) => entry.kind == _EntryKind.payroll)
        .toList();
    final total = periods.fold<int>(0, (sum, entry) {
      return sum + (entry.payload as PayrollPeriod).totalWages;
    });
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        _PageIntro(
          title: 'Gaji mingguan',
          description:
              'Periode otomatis Senin–Sabtu. Nama petugas disalin dari rekap '
              'terakhir; isi hari, jam, dan upah yang baru.',
        ),
        Card(
          child: ListTile(
            leading: const Icon(
              Icons.payments_outlined,
              color: AppColors.primary,
            ),
            title: const Text('Total periode contoh'),
            subtitle: Text(PayrollReportFormatter.formatAmount(total)),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => _editPayroll(),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Buat rekap mingguan'),
        ),
        const SizedBox(height: 24),
        _SectionHeading(title: 'Riwayat rekap', count: periods.length),
        if (periods.isEmpty)
          const _EmptyPreview(text: 'Belum ada rekap gaji.')
        else
          for (final entry in periods) _entryCard(entry),
      ],
    );
  }

  Widget _notesPage() {
    final query = _searchController.text.trim().toLowerCase();
    final notes = _activeEntries(_PreviewSection.notes)
        .where((entry) => entry.kind == _EntryKind.note)
        .where(
          (entry) =>
              query.isEmpty ||
              entry.title.toLowerCase().contains(query) ||
              entry.subtitle.toLowerCase().contains(query),
        )
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        _PageIntro(
          title: 'Catatan bebas',
          description: 'Simpan hal penting, lalu buka atau salin kapan saja.',
        ),
        FilledButton.icon(
          onPressed: () => _editNote(),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Buat catatan'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Cari catatan',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 20),
        _SectionHeading(title: 'Catatan aktif', count: notes.length),
        if (notes.isEmpty)
          const _EmptyPreview(text: 'Catatan tidak ditemukan.')
        else
          for (final entry in notes) _entryCard(entry),
      ],
    );
  }

  Widget _archivePage() {
    final state = _showTrash ? 'trash' : 'archived';
    final items = _entries.where((entry) => entry.state == state).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        _PageIntro(
          title: 'Arsip dan sampah',
          description:
              'Coba salin, pulihkan, atau hapus contoh secara permanen.',
        ),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('Arsip')),
            ButtonSegment(value: true, label: Text('Sampah')),
          ],
          selected: {_showTrash},
          onSelectionChanged: (selection) {
            setState(() => _showTrash = selection.single);
          },
        ),
        const SizedBox(height: 20),
        _SectionHeading(
          title: _showTrash ? 'Sampah' : 'Arsip',
          count: items.length,
        ),
        if (items.isEmpty)
          _EmptyPreview(
            text: _showTrash ? 'Sampah masih kosong.' : 'Arsip masih kosong.',
          )
        else
          for (final entry in items) _entryCard(entry),
      ],
    );
  }

  Widget _backupPage() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        _PageIntro(
          title: 'Backup dan pemulihan',
          description:
              'Di aplikasi Android, bagian ini menyimpan dan memulihkan '
              'database SQLite.',
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Text(
              'Preview web tidak membuat file database. Tombol di bawah hanya '
              'menunjukkan alur layar; data demo tidak akan dipindahkan ke Android.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ),
        const SizedBox(height: 16),
        _BackupPreviewAction(
          icon: Icons.save_alt_rounded,
          title: 'Simpan file backup',
          description: 'Pilih lokasi untuk menyimpan data aplikasi.',
          buttonLabel: 'Coba alur simpan backup',
          onPressed: () => _showDemoMessage(
            'Di aplikasi Android, file database akan disimpan ke lokasi pilihan.',
          ),
        ),
        const SizedBox(height: 12),
        _BackupPreviewAction(
          icon: Icons.share_outlined,
          title: 'Bagikan file backup',
          description: 'Kirim salinan database ke tempat yang aman.',
          buttonLabel: 'Coba alur berbagi',
          onPressed: () => _showDemoMessage(
            'Di aplikasi Android, menu berbagi akan membuka pilihan aplikasi.',
          ),
        ),
        const SizedBox(height: 12),
        _BackupPreviewAction(
          icon: Icons.restore_rounded,
          title: 'Pulihkan dari file backup',
          description: 'Data lama akan diganti setelah file diperiksa.',
          buttonLabel: 'Coba alur pemulihan',
          onPressed: () => _showDemoMessage(
            'Mode preview tidak mengubah atau memulihkan database.',
          ),
        ),
      ],
    );
  }

  List<_DemoEntry> _activeEntries(_PreviewSection section) {
    return _entries
        .where((entry) => entry.section == section && entry.state == 'active')
        .toList();
  }

  Widget _entryCard(_DemoEntry entry) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: ExcludeSemantics(
                child: Icon(
                  _entryIcon(entry.kind),
                  color: AppColors.primary,
                  size: 28,
                ),
              ),
              title: Text(
                entry.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                entry.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const ExcludeSemantics(
                child: Icon(Icons.chevron_right_rounded, size: 28),
              ),
              onTap: () => _showEntryDetails(entry),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: OutlinedButton.icon(
                onPressed: () => _copy(entry.copyText),
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Salin teks'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _entryIcon(_EntryKind kind) {
    return switch (kind) {
      _EntryKind.group => Icons.groups_outlined,
      _EntryKind.transaction => Icons.receipt_long_outlined,
      _EntryKind.payroll => Icons.payments_outlined,
      _EntryKind.note => Icons.note_alt_outlined,
    };
  }

  Future<void> _openMobileMenu() async {
    final selected = await showModalBottomSheet<_PreviewSection>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
          children: [
            for (final section in _mainSections)
              ListTile(
                leading: Icon(section.icon),
                title: Text(section.title),
                selected: section == _section,
                onTap: () => Navigator.pop(context, section),
              ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) _selectSection(selected);
  }

  void _selectSection(_PreviewSection section) {
    setState(() {
      _section = section;
      if (section != _PreviewSection.notes) _searchController.clear();
    });
  }

  Future<void> _showEntryDetails(_DemoEntry entry) async {
    final action = await showDialog<_PreviewAction>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(entry.title),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SelectableText(entry.copyText),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () =>
                      Navigator.pop(dialogContext, _PreviewAction.copy),
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('Salin teks'),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      Navigator.pop(dialogContext, _PreviewAction.share),
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Bagikan'),
                ),
                if (entry.state == 'active')
                  OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.pop(dialogContext, _PreviewAction.edit),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Ubah data'),
                  ),
                if (entry.state == 'active')
                  TextButton.icon(
                    onPressed: () =>
                        Navigator.pop(dialogContext, _PreviewAction.archive),
                    icon: const Icon(Icons.archive_outlined),
                    label: const Text('Arsipkan'),
                  ),
                if (entry.state != 'trash')
                  TextButton.icon(
                    onPressed: () =>
                        Navigator.pop(dialogContext, _PreviewAction.trash),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Pindahkan ke sampah'),
                  ),
                if (entry.state != 'active')
                  OutlinedButton.icon(
                    onPressed: () =>
                        Navigator.pop(dialogContext, _PreviewAction.restore),
                    icon: const Icon(Icons.restore_rounded),
                    label: const Text('Pulihkan'),
                  ),
                if (entry.state == 'trash')
                  TextButton.icon(
                    onPressed: () => Navigator.pop(
                      dialogContext,
                      _PreviewAction.deletePermanently,
                    ),
                    icon: const Icon(Icons.delete_forever_outlined),
                    label: const Text('Hapus selamanya'),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );

    if (!mounted || action == null) return;
    switch (action) {
      case _PreviewAction.copy:
        await _copy(entry.copyText);
      case _PreviewAction.share:
        await _share(entry.copyText);
      case _PreviewAction.edit:
        await _editEntry(entry);
      case _PreviewAction.archive:
        await _changeEntryState(entry, 'archived');
      case _PreviewAction.trash:
        await _changeEntryState(entry, 'trash');
      case _PreviewAction.restore:
        setState(() => entry.state = 'active');
        _showDemoMessage('Catatan dipulihkan ke daftar aktif.');
      case _PreviewAction.deletePermanently:
        await _deletePermanently(entry);
    }
  }

  Future<void> _changeEntryState(_DemoEntry entry, String state) async {
    final isTrash = state == 'trash';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isTrash ? 'Pindahkan ke sampah?' : 'Arsipkan catatan?'),
        content: Text(
          isTrash
              ? 'Catatan ini masih bisa dipulihkan dari sampah.'
              : 'Catatan tetap tersimpan dan bisa dipulihkan dari arsip.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(isTrash ? 'Pindahkan' : 'Arsipkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => entry.state = state);
    _showDemoMessage(
      isTrash ? 'Catatan dipindahkan ke sampah.' : 'Catatan diarsipkan.',
    );
  }

  Future<void> _deletePermanently(_DemoEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus selamanya?'),
        content: const Text('Data ini tidak bisa dipulihkan lagi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus selamanya'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _entries.remove(entry));
    _showDemoMessage('Contoh dihapus dari demo.');
  }

  Future<void> _editEntry(_DemoEntry entry) async {
    switch (entry.kind) {
      case _EntryKind.group:
        await _editGroup(entry: entry);
      case _EntryKind.note:
        await _editNote(entry: entry);
      case _EntryKind.transaction:
        await _editTransaction(
          defaultType: (entry.payload as KasTransaction).type,
          entry: entry,
        );
      case _EntryKind.payroll:
        await _editPayroll(entry: entry);
    }
  }

  Future<void> _editNote({_DemoEntry? entry}) async {
    final current = entry?.payload as NoteRecord?;
    final titleController = TextEditingController(text: current?.title ?? '');
    final bodyController = TextEditingController(text: current?.body ?? '');
    final formKey = GlobalKey<FormState>();

    try {
      final draft = await _showPreviewDialog<_NoteDraft>(
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: Text(entry == null ? 'Catatan baru' : 'Ubah catatan'),
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(dialogContext).height * .6,
            ),
            child: SizedBox(
              width: 520,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: titleController,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Judul catatan',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: bodyController,
                        minLines: 5,
                        maxLines: 10,
                        keyboardType: TextInputType.multiline,
                        decoration: const InputDecoration(
                          labelText: 'Isi catatan',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                if (titleController.text.trim().isEmpty &&
                    bodyController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Isi judul atau isi catatan dulu.'),
                    ),
                  );
                  return;
                }
                Navigator.pop(
                  dialogContext,
                  _NoteDraft(
                    title: titleController.text.trim(),
                    body: bodyController.text,
                  ),
                );
              },
              child: const Text('Simpan catatan'),
            ),
          ],
        ),
      );
      if (draft == null || !mounted) return;
      final note = NoteRecord(
        id: current?.id ?? _nextId,
        title: draft.title,
        body: draft.body,
      );
      setState(() {
        if (entry == null) {
          _entries.add(
            _DemoEntry(
              id: 'note-${_nextId++}',
              section: _PreviewSection.notes,
              kind: _EntryKind.note,
              title: note.title,
              subtitle: note.body,
              copyText: NotesFormatter.format(note),
              payload: note,
            ),
          );
        } else {
          entry
            ..title = note.title
            ..subtitle = note.body
            ..copyText = NotesFormatter.format(note)
            ..payload = note;
        }
      });
      _showDemoMessage('Catatan tersimpan di demo sementara.');
    } finally {
      titleController.dispose();
      bodyController.dispose();
    }
  }

  Future<void> _editGroup({_DemoEntry? entry}) async {
    final current = entry?.payload as Poktan?;
    final controllers = <String, TextEditingController>{
      'name': TextEditingController(text: current?.name ?? ''),
      'hamlet': TextEditingController(text: current?.hamlet ?? ''),
      'village': TextEditingController(text: current?.village ?? ''),
      'district': TextEditingController(text: current?.district ?? ''),
      'regency': TextEditingController(text: current?.regency ?? ''),
      'contact': TextEditingController(text: current?.contactName ?? ''),
      'phone': TextEditingController(text: current?.phone ?? ''),
      'location': TextEditingController(text: current?.deliveryLocation ?? ''),
    };
    final formKey = GlobalKey<FormState>();

    try {
      final result = await _showPreviewDialog<bool>(
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: Text(entry == null ? 'Tambah kelompok' : 'Ubah kelompok'),
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(dialogContext).height * .6,
            ),
            child: SizedBox(
              width: 520,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _input(
                        controllers['name']!,
                        'Nama kelompok *',
                        required: true,
                      ),
                      _input(controllers['hamlet']!, 'Dusun'),
                      _input(controllers['village']!, 'Desa'),
                      _input(controllers['district']!, 'Kecamatan'),
                      _input(controllers['regency']!, 'Kabupaten'),
                      _input(controllers['contact']!, 'Penanggung jawab'),
                      _input(controllers['phone']!, 'Nomor HP'),
                      _input(controllers['location']!, 'Lokasi pengiriman'),
                    ],
                  ),
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                formKey.currentState!.validate(),
              ),
              child: const Text('Simpan kelompok'),
            ),
          ],
        ),
      );
      if (result != true || !mounted) return;

      final group = Poktan(
        id: current?.id ?? _nextId,
        name: controllers['name']!.text.trim(),
        hamlet: controllers['hamlet']!.text.trim(),
        village: controllers['village']!.text.trim(),
        district: controllers['district']!.text.trim(),
        regency: controllers['regency']!.text.trim(),
        contactName: controllers['contact']!.text.trim(),
        phone: controllers['phone']!.text.trim(),
        deliveryLocation: controllers['location']!.text.trim(),
      );
      setState(() {
        if (entry == null) {
          _entries.add(
            _DemoEntry(
              id: 'group-${_nextId++}',
              section: _PreviewSection.poktan,
              kind: _EntryKind.group,
              title: group.name,
              subtitle: 'Dusun ${group.hamlet}, Desa ${group.village}',
              copyText: PoktanReportFormatter.formatGroup(group),
              payload: group,
            ),
          );
        } else {
          entry
            ..title = group.name
            ..subtitle = 'Dusun ${group.hamlet}, Desa ${group.village}'
            ..copyText = PoktanReportFormatter.formatGroup(group)
            ..payload = group;
        }
      });
      _showDemoMessage('Data kelompok tersimpan di demo sementara.');
    } finally {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    }
  }

  Future<void> _editTransaction({
    required String defaultType,
    _DemoEntry? entry,
  }) async {
    final current = entry?.payload as KasTransaction?;
    final descriptionController = TextEditingController(
      text: current?.description ?? '',
    );
    final amountController = TextEditingController(
      text: current?.amount.toString() ?? '',
    );
    final formKey = GlobalKey<FormState>();
    var type = current?.type ?? defaultType;

    try {
      final draft = await _showPreviewDialog<_TransactionDraft>(
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            scrollable: true,
            title: Text(entry == null ? 'Tambah transaksi' : 'Ubah transaksi'),
            content: SizedBox(
              width: 480,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: 'income',
                          label: Text('Pemasukan'),
                        ),
                        ButtonSegment(
                          value: 'expense',
                          label: Text('Pengeluaran'),
                        ),
                      ],
                      selected: {type},
                      onSelectionChanged: (selection) {
                        setDialogState(() => type = selection.single);
                      },
                    ),
                    const SizedBox(height: 12),
                    _input(
                      descriptionController,
                      'Keterangan *',
                      required: true,
                    ),
                    _input(
                      amountController,
                      'Nominal (Rupiah) *',
                      required: true,
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () {
                  if (!formKey.currentState!.validate()) return;
                  final amount = int.tryParse(amountController.text);
                  if (amount == null || amount <= 0) return;
                  Navigator.pop(
                    dialogContext,
                    _TransactionDraft(
                      type: type,
                      description: descriptionController.text.trim(),
                      amount: amount,
                    ),
                  );
                },
                child: const Text('Simpan transaksi'),
              ),
            ],
          ),
        ),
      );
      if (draft == null || !mounted) return;
      final transaction = KasTransaction(
        id: current?.id ?? _nextId,
        date: _todayIso(),
        type: draft.type,
        description: draft.description,
        amount: draft.amount,
      );
      final updatedEntry = _DemoEntry(
        id: entry?.id ?? 'cash-${_nextId++}',
        section: _PreviewSection.kas,
        kind: _EntryKind.transaction,
        title: transaction.description,
        subtitle:
            '${transaction.isIncome ? 'Pemasukan' : 'Pengeluaran'} · '
            '${KasReportFormatter.formatRupiah(transaction.amount)}',
        copyText: KasReportFormatter.formatTransaction(transaction),
        payload: transaction,
      );
      setState(() {
        if (entry == null) {
          _entries.add(updatedEntry);
        } else {
          entry
            ..title = updatedEntry.title
            ..subtitle = updatedEntry.subtitle
            ..copyText = updatedEntry.copyText
            ..payload = transaction;
        }
      });
      _showDemoMessage('Transaksi tersimpan di demo sementara.');
    } finally {
      descriptionController.dispose();
      amountController.dispose();
    }
  }

  Future<void> _editPayroll({_DemoEntry? entry}) async {
    final current = entry?.payload as PayrollPeriod?;
    final defaultPeriod = PayrollPeriodRange.forDate(DateTime.now());
    final previousWorkers =
        current?.workers ?? _previousPayrollWorkers(defaultPeriod.startDate);
    final workerFields = <_PreviewPayrollWorkerFields>[
      for (final worker in previousWorkers)
        _PreviewPayrollWorkerFields(
          name: worker.name,
          workDays: current == null ? null : worker.workDays,
          workHours: current == null ? null : worker.workHours,
          wageAmount: current == null ? null : worker.wageAmount,
        ),
    ];
    if (workerFields.isEmpty) {
      workerFields.add(_PreviewPayrollWorkerFields());
    }
    final controllers = <String, TextEditingController>{
      'start': TextEditingController(
        text: current?.startDate ?? _dateKey(defaultPeriod.startDate),
      ),
      'end': TextEditingController(
        text: current?.endDate ?? _dateKey(defaultPeriod.endDate),
      ),
    };
    final formKey = GlobalKey<FormState>();

    try {
      final result = await _showPreviewDialog<bool>(
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            scrollable: true,
            title: Text(entry == null ? 'Rekap gaji baru' : 'Ubah rekap gaji'),
            content: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(dialogContext).height * .6,
              ),
              child: SizedBox(
                width: 520,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Periode otomatis Senin–Sabtu. Siapkan rekap '
                          'sebelum pembayaran Sabtu.',
                          style: Theme.of(dialogContext).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        _input(
                          controllers['start']!,
                          'Mulai (YYYY-MM-DD)',
                          required: true,
                          validator: _validateDate,
                        ),
                        _input(
                          controllers['end']!,
                          'Selesai (YYYY-MM-DD)',
                          required: true,
                          validator: (value) {
                            final endDate = DateTime.tryParse(value ?? '');
                            if (endDate == null) {
                              return 'Gunakan format tanggal YYYY-MM-DD.';
                            }
                            final startDate = DateTime.tryParse(
                              controllers['start']!.text,
                            );
                            if (startDate != null &&
                                endDate.isBefore(startDate)) {
                              return 'Tanggal selesai harus setelah tanggal mulai.';
                            }
                            return null;
                          },
                        ),
                        const Divider(height: 24),
                        for (
                          var index = 0;
                          index < workerFields.length;
                          index++
                        )
                          Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'Petugas ${index + 1}',
                                          style: Theme.of(dialogContext)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                      ),
                                      if (workerFields.length > 1)
                                        IconButton(
                                          tooltip: 'Hapus petugas ini',
                                          onPressed: () {
                                            workerFields
                                                .removeAt(index)
                                                .dispose();
                                            setDialogState(() {});
                                          },
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                          ),
                                        ),
                                    ],
                                  ),
                                  _input(
                                    workerFields[index].name,
                                    'Nama petugas *',
                                    required: true,
                                  ),
                                  _input(
                                    workerFields[index].days,
                                    'Jumlah hari kerja *',
                                    required: true,
                                    keyboardType: TextInputType.number,
                                    validator: _validateNonNegativeInteger,
                                  ),
                                  _input(
                                    workerFields[index].hours,
                                    'Jumlah jam kerja *',
                                    required: true,
                                    keyboardType: TextInputType.number,
                                    validator: _validateNonNegativeInteger,
                                  ),
                                  _input(
                                    workerFields[index].wage,
                                    'Nominal upah (Rupiah) *',
                                    required: true,
                                    keyboardType: TextInputType.number,
                                    validator: _validateNonNegativeInteger,
                                    onChanged: (_) => setDialogState(() {}),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        OutlinedButton.icon(
                          onPressed: () {
                            setDialogState(
                              () => workerFields.add(
                                _PreviewPayrollWorkerFields(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.person_add_alt_1_rounded),
                          label: const Text('Tambah petugas'),
                        ),
                        const SizedBox(height: 12),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'Total upah: ${PayrollReportFormatter.formatAmount(workerFields.fold<int>(0, (total, worker) => total + (int.tryParse(worker.wage.text) ?? 0)))}',
                              style: Theme.of(dialogContext)
                                  .textTheme
                                  .titleMedium,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(
                  dialogContext,
                  formKey.currentState!.validate(),
                ),
                child: const Text('Simpan rekap'),
              ),
            ],
          ),
        ),
      );
      if (result != true || !mounted) return;
      final startDateText = controllers['start']!.text.trim();
      final endDateText = controllers['end']!.text.trim();
      final startDate = DateTime.parse(startDateText);
      final endDate = DateTime.parse(endDateText);
      if (endDate.isBefore(startDate)) {
        _showDemoMessage('Tanggal selesai tidak boleh sebelum tanggal mulai.');
        return;
      }
      final period = PayrollPeriod(
        id: current?.id ?? _nextId,
        startDate: _dateKey(startDate),
        endDate: _dateKey(endDate),
        workers: [
          for (final worker in workerFields)
            PayrollWorker(
              name: worker.name.text.trim(),
              workDays: int.parse(worker.days.text.trim()),
              workHours: int.parse(worker.hours.text.trim()),
              wageAmount: int.parse(worker.wage.text.trim()),
            ),
        ],
        createdAt: DateTime.now().toUtc().toIso8601String(),
      );
      final updatedEntry = _DemoEntry(
        id: entry?.id ?? 'payroll-${_nextId++}',
        section: _PreviewSection.payroll,
        kind: _EntryKind.payroll,
        title: 'Rekap gaji manpower',
        subtitle: PayrollReportFormatter.formatPeriodRange(
          period.startDate,
          period.endDate,
        ),
        copyText: PayrollReportFormatter.format(period),
        payload: period,
      );
      setState(() {
        if (entry == null) {
          _entries.add(updatedEntry);
        } else {
          entry
            ..title = updatedEntry.title
            ..subtitle = updatedEntry.subtitle
            ..copyText = updatedEntry.copyText
            ..payload = period;
        }
      });
      _showDemoMessage('Rekap tersimpan di demo sementara.');
    } on FormatException {
      if (mounted) {
        _showDemoMessage('Periksa format tanggal. Gunakan YYYY-MM-DD.');
      }
    } finally {
      for (final controller in controllers.values) {
        controller.dispose();
      }
      for (final worker in workerFields) {
        worker.dispose();
      }
    }
  }

  String? _validateDate(String? value) {
    return DateTime.tryParse(value?.trim() ?? '') == null
        ? 'Gunakan format tanggal YYYY-MM-DD.'
        : null;
  }

  String? _validateNonNegativeInteger(String? value) {
    final number = int.tryParse(value?.trim() ?? '');
    if (number == null) return 'Masukkan angka.';
    if (number < 0) return 'Angka tidak boleh negatif.';
    return null;
  }

  Widget _input(
    TextEditingController controller,
    String label, {
    bool required = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: TextCapitalization.sentences,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator:
            validator ??
            (required
                ? (value) => value == null || value.trim().isEmpty
                      ? 'Bagian ini harus diisi.'
                      : null
                : null),
      ),
    );
  }

  Future<void> _showCashReport() async {
    final transactions = _entries
        .where(
          (entry) =>
              entry.kind == _EntryKind.transaction && entry.state != 'trash',
        )
        .map((entry) => entry.payload as KasTransaction)
        .toList();
    final income = transactions
        .where((transaction) => transaction.isIncome)
        .fold<int>(0, (total, transaction) => total + transaction.amount);
    final expense = transactions
        .where((transaction) => !transaction.isIncome)
        .fold<int>(0, (total, transaction) => total + transaction.amount);
    final report = KasReportData(
      startDate: '2026-12-01',
      endDate: '2026-12-31',
      openingBalance: 64000,
      transactions: transactions,
      totalIncome: income,
      totalExpense: expense,
    );
    await _showReport(
      title: 'Laporan kas',
      text: KasReportFormatter.format(report),
    );
  }

  Future<void> _showReport({
    required String title,
    required String text,
  }) async {
    final action = await showDialog<_PreviewAction>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 540,
          child: SingleChildScrollView(child: SelectableText(text)),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(dialogContext, _PreviewAction.copy),
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Salin teks'),
          ),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(dialogContext, _PreviewAction.share),
            icon: const Icon(Icons.share_outlined),
            label: const Text('Bagikan'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
    if (action == _PreviewAction.copy) await _copy(text);
    if (action == _PreviewAction.share) await _share(text);
  }

  Future<T?> _showPreviewDialog<T>({required WidgetBuilder builder}) async {
    TransitionRoute<T>? route;
    final result = await showDialog<T>(
      context: context,
      builder: (dialogContext) {
        route = ModalRoute.of<T>(dialogContext);
        return builder(dialogContext);
      },
    );
    await route?.completed;
    return result;
  }

  Future<void> _copy(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) _showDemoMessage('Teks disalin.');
    } on PlatformException {
      if (mounted) {
        _showDemoMessage('Teks belum bisa disalin dari browser ini.');
      }
    }
  }

  Future<void> _share(String text) async {
    try {
      final result = await SharePlus.instance.share(
        ShareParams(text: text, subject: 'Catatan'),
      );
      if (!mounted) return;
      if (result.status == ShareResultStatus.unavailable) {
        await _copy(text);
      } else {
        _showDemoMessage(
          result.status == ShareResultStatus.dismissed
              ? 'Berbagi dibatalkan.'
              : 'Teks siap dibagikan.',
        );
      }
    } on Exception {
      if (mounted) _showDemoMessage('Menu berbagi browser tidak tersedia.');
    }
  }

  void _showDemoMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _todayIso() {
    final date = DateTime.now();
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}

enum _PreviewAction {
  copy,
  share,
  edit,
  archive,
  trash,
  restore,
  deletePermanently,
}

class _NoteDraft {
  const _NoteDraft({required this.title, required this.body});

  final String title;
  final String body;
}

class _TransactionDraft {
  const _TransactionDraft({
    required this.type,
    required this.description,
    required this.amount,
  });

  final String type;
  final String description;
  final int amount;
}

class _PreviewMenuCard extends StatelessWidget {
  const _PreviewMenuCard({required this.section, required this.onTap});

  final _PreviewSection section;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Icon(section.icon, color: AppColors.primary, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      section.subtitle,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageIntro extends StatelessWidget {
  const _PageIntro({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(description, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          Text('$count', style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _EmptyPreview extends StatelessWidget {
  const _EmptyPreview({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyLarge,
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _BackupPreviewAction extends StatelessWidget {
  const _BackupPreviewAction({
    required this.icon,
    required this.title,
    required this.description,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String description;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: Icon(icon, color: AppColors.primary, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(description, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onPressed,
                child: Text(buttonLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
