import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../archive/archive_screen.dart';
import '../kas/kas_screen.dart';
import '../notes/notes_list_screen.dart';
import '../payroll/payroll_list_screen.dart';
import '../poktan/poktan_list_screen.dart';
import 'app_module.dart';
import 'module_placeholder_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final modules = AppModule.values;

    return Scaffold(
      appBar: AppBar(title: const Text('Catatan Bapak')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            Text(
              'Mau mencatat apa?',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Pilih salah satu menu di bawah.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var index = 0; index < modules.length; index++) ...[
                    _ModuleTile(module: modules[index]),
                    if (index < modules.length - 1) const Divider(),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Catatan tersimpan di perangkat ini.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _ModuleTile extends StatelessWidget {
  const _ModuleTile({required this.module});

  final AppModule module;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: ValueKey('module-${module.name}'),
      leading: ExcludeSemantics(
        child: Icon(module.icon, color: AppColors.primary, size: 30),
      ),
      title: Text(module.title),
      subtitle: Text(module.subtitle),
      trailing: const ExcludeSemantics(
        child: Icon(Icons.chevron_right_rounded, size: 28),
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => module == AppModule.poktan
              ? const PoktanListScreen()
              : module == AppModule.kas
              ? const KasScreen()
              : module == AppModule.payroll
              ? const PayrollListScreen()
              : module == AppModule.notes
              ? const NotesListScreen()
              : module == AppModule.more
              ? const ArchiveScreen()
              : ModulePlaceholderScreen(module: module),
        ),
      ),
    );
  }
}
