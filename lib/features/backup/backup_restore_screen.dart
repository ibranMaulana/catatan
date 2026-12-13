import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_theme.dart';
import 'database_backup_service.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key, this.service});

  final DatabaseBackupService? service;

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  late final DatabaseBackupService _service;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? DatabaseBackupService();
  }

  Future<void> _saveBackup() async {
    setState(() => _busy = true);
    try {
      final bytes = await _service.createBackupBytes();
      final uri = await FilePicker.saveFile(
        dialogTitle: 'Simpan backup Catatan Bapak',
        fileName: _service.createFileName(),
        mimeType: 'application/vnd.sqlite3',
        bytes: bytes,
      );
      if (!mounted) return;
      _showMessage(
        uri == null
            ? 'Penyimpanan backup dibatalkan.'
            : 'File backup berhasil disimpan.',
      );
    } on Exception {
      if (mounted) _showMessage('Backup belum berhasil dibuat. Coba lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareBackup() async {
    setState(() => _busy = true);
    try {
      final file = await _service.createTemporaryBackupFile();
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/vnd.sqlite3')],
          subject: 'Backup Catatan Bapak',
        ),
      );
      if (!mounted) return;
      final message = switch (result.status) {
        ShareResultStatus.success => 'File backup siap dibagikan.',
        ShareResultStatus.dismissed => 'Berbagi backup dibatalkan.',
        ShareResultStatus.unavailable => 'Menu berbagi tidak tersedia.',
      };
      _showMessage(message);
    } on Exception {
      if (mounted) _showMessage('Backup belum bisa dibagikan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup() async {
    List<PlatformFile> selection;
    try {
      selection = await FilePicker.pickFiles(
        dialogTitle: 'Pilih file backup Catatan Bapak',
        type: FileType.custom,
        allowedExtensions: const ['db', 'sqlite', 'sqlite3'],
      );
    } on Exception {
      if (mounted) _showMessage('File backup tidak bisa dibuka.');
      return;
    }
    if (selection.isEmpty) return;
    final selectedFile = selection.single;
    final selectedPath = selectedFile.path;
    if (selectedPath == null) {
      if (mounted) {
        _showMessage('File tidak bisa dibaca. Coba pilih file .db.');
      }
      return;
    }
    if (!mounted) return;

    setState(() => _busy = true);
    try {
      await _service.validateBackup(selectedPath);
    } on FormatException catch (error) {
      if (mounted) _showMessage(error.message);
      return;
    } on Exception {
      if (mounted) _showMessage('File backup tidak bisa dibaca.');
      return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pulihkan data dari backup?'),
        content: const Text(
          'Data saat ini akan diganti. Aplikasi akan menyimpan salinan data '
          'sekarang sebelum pemulihan dimulai.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Pulihkan data'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await _service.restoreBackup(selectedPath);
      if (mounted) _showMessage('Data berhasil dipulihkan dari backup.');
    } on FormatException catch (error) {
      if (mounted) _showMessage(error.message);
    } on Exception {
      if (mounted) {
        _showMessage(
          'Pemulihan gagal. Jangan hapus file backup dan periksa kembali data.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup dan pemulihan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Text(
              'Simpan salinan data di tempat yang aman. Backup bisa dipakai '
              'untuk memindahkan catatan ke perangkat lain.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            _BackupActionCard(
              icon: Icons.save_alt_rounded,
              title: 'Simpan file backup',
              description: 'Pilih lokasi untuk menyimpan semua data aplikasi.',
              buttonLabel: 'Simpan backup',
              onPressed: _busy ? null : _saveBackup,
            ),
            const SizedBox(height: 12),
            _BackupActionCard(
              icon: Icons.share_outlined,
              title: 'Bagikan file backup',
              description:
                  'Kirim file backup ke perangkat atau penyimpanan lain.',
              buttonLabel: 'Bagikan backup',
              onPressed: _busy ? null : _shareBackup,
            ),
            const SizedBox(height: 12),
            _BackupActionCard(
              icon: Icons.restore_rounded,
              title: 'Pulihkan dari file backup',
              description:
                  'Pilih file .db yang dibuat oleh aplikasi Catatan Bapak.',
              buttonLabel: 'Pilih file backup',
              onPressed: _busy ? null : _restoreBackup,
            ),
            if (_busy) ...[
              const SizedBox(height: 24),
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 8),
              Text(
                'Sedang memproses data…',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BackupActionCard extends StatelessWidget {
  const _BackupActionCard({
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
  final VoidCallback? onPressed;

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
                  child: Icon(icon, size: 28, color: AppColors.primary),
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
