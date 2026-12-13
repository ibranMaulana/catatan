import 'package:material_ui/material_ui.dart';

enum AppModule {
  poktan(
    title: 'Poktan',
    subtitle: 'Kelompok tani dan laporan distribusi',
    icon: Icons.groups_outlined,
    stage: 'Tahap 2',
  ),
  kas(
    title: 'Kas',
    subtitle: 'Pemasukan dan pengeluaran',
    icon: Icons.account_balance_wallet_outlined,
    stage: 'Tahap 3',
  ),
  payroll(
    title: 'Gaji mingguan',
    subtitle: 'Rekap gaji petugas',
    icon: Icons.payments_outlined,
    stage: 'Tahap 4',
  ),
  notes(
    title: 'Catatan bebas',
    subtitle: 'Catat hal penting sehari-hari',
    icon: Icons.edit_note_rounded,
    stage: 'Tahap 5',
  ),
  more(
    title: 'Arsip dan pengaturan',
    subtitle: 'Catatan lama dan pengelolaan data',
    icon: Icons.folder_open_outlined,
    stage: 'Tahap 5–6',
  );

  const AppModule({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.stage,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String stage;
}
