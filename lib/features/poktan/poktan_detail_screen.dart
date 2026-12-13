import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import 'poktan_form_screen.dart';
import 'poktan_models.dart';
import 'poktan_report_screens.dart';
import 'poktan_repository.dart';

class PoktanDetailScreen extends StatefulWidget {
  const PoktanDetailScreen({
    required this.groupId,
    required this.repository,
    super.key,
  });

  final int groupId;
  final PoktanRepository repository;

  @override
  State<PoktanDetailScreen> createState() => _PoktanDetailScreenState();
}

class _PoktanDetailScreenState extends State<PoktanDetailScreen> {
  late Future<Poktan> _group;
  late Future<List<PoktanReport>> _reports;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _group = widget.repository.getGroup(widget.groupId);
    _reports = widget.repository.getReports(widget.groupId);
  }

  Future<void> _editGroup(Poktan group) async {
    await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (context) =>
            PoktanFormScreen(group: group, repository: widget.repository),
      ),
    );
    if (mounted) setState(_reload);
  }

  Future<void> _addReport(Poktan group) async {
    final reportId = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (context) =>
            PoktanReportFormScreen(group: group, repository: widget.repository),
      ),
    );
    if (mounted && reportId != null) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => PoktanReportDetailScreen(
            reportId: reportId,
            repository: widget.repository,
          ),
        ),
      );
      if (mounted) setState(_reload);
    }
  }

  Future<void> _changeState(String state) async {
    try {
      await widget.repository.setGroupState(widget.groupId, state);
      if (mounted) Navigator.of(context).pop();
    } on Exception {
      if (mounted) _showStateError();
    } on StateError {
      if (mounted) _showStateError();
    }
  }

  Future<void> _confirmChangeState({
    required String title,
    required String message,
    required String state,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, lanjutkan'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await _changeState(state);
  }

  void _showStateError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Perubahan belum tersimpan. Coba lagi.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail kelompok'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => setState(_reload),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<Poktan>(
        future: _group,
        builder: (context, groupSnapshot) {
          if (groupSnapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Data kelompok tidak bisa dibuka.'),
              ),
            );
          }
          if (!groupSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final group = groupSnapshot.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Text(
                group.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (group.recordState == 'archived') ...[
                const SizedBox(height: 8),
                Text(
                  'Kelompok ini berada di arsip.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _InfoRow(label: 'Dusun', value: group.hamlet),
                      _InfoRow(label: 'Desa', value: group.village),
                      _InfoRow(label: 'Kecamatan', value: group.district),
                      _InfoRow(label: 'Kabupaten', value: group.regency),
                      _InfoRow(
                        label: 'Penanggung jawab',
                        value: group.contactName,
                      ),
                      _InfoRow(label: 'Nomor HP', value: group.phone),
                      _InfoRow(
                        label: 'Lokasi pengiriman',
                        value: group.deliveryLocation,
                      ),
                      _InfoRow(label: 'Keterangan', value: group.description),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _editGroup(group),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Ubah data kelompok'),
              ),
              if (group.recordState == 'active') ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => _addReport(group),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Buat laporan distribusi'),
                ),
              ],
              const SizedBox(height: 28),
              Text(
                'Riwayat distribusi',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              FutureBuilder<List<PoktanReport>>(
                future: _reports,
                builder: (context, reportSnapshot) {
                  if (reportSnapshot.hasError) {
                    return const Text('Riwayat laporan tidak bisa dibuka.');
                  }
                  if (!reportSnapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final reports = reportSnapshot.data!;
                  if (reports.isEmpty) {
                    return Text(
                      'Belum ada laporan distribusi.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    );
                  }
                  return Card(
                    child: Column(
                      children: [
                        for (
                          var index = 0;
                          index < reports.length;
                          index++
                        ) ...[
                          ListTile(
                            leading: const ExcludeSemantics(
                              child: Icon(
                                Icons.receipt_long_outlined,
                                color: AppColors.primary,
                              ),
                            ),
                            title: Text(
                              '${reports[index].quantity} ${reports[index].unit}',
                            ),
                            subtitle: Text(
                              _formatDate(reports[index].reportDate),
                            ),
                            trailing: const ExcludeSemantics(
                              child: Icon(Icons.chevron_right_rounded),
                            ),
                            onTap: () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (context) => PoktanReportDetailScreen(
                                  reportId: reports[index].id!,
                                  repository: widget.repository,
                                ),
                              ),
                            ),
                          ),
                          if (index < reports.length - 1) const Divider(),
                        ],
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),
              if (group.recordState == 'active')
                OutlinedButton.icon(
                  onPressed: () => _confirmChangeState(
                    title: 'Arsipkan kelompok?',
                    message: 'Data tetap tersimpan dan bisa dipulihkan nanti.',
                    state: 'archived',
                  ),
                  icon: const Icon(Icons.archive_outlined),
                  label: const Text('Arsipkan kelompok'),
                )
              else if (group.recordState == 'archived')
                OutlinedButton.icon(
                  onPressed: () => _confirmChangeState(
                    title: 'Pulihkan kelompok?',
                    message: 'Kelompok akan kembali ke daftar aktif.',
                    state: 'active',
                  ),
                  icon: const Icon(Icons.unarchive_outlined),
                  label: const Text('Pulihkan ke daftar aktif'),
                ),
              if (group.recordState != 'trash') ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () => _confirmChangeState(
                    title: 'Pindahkan ke sampah?',
                    message:
                        'Kelompok bisa dipulihkan dari sampah. '
                        'Riwayat distribusi tetap tersimpan.',
                    state: 'trash',
                  ),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.expense,
                  ),
                  label: const Text('Pindahkan ke sampah'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  String _formatDate(String value) {
    final date = DateTime.parse(value);
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 2),
            Text(value, style: Theme.of(context).textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}
