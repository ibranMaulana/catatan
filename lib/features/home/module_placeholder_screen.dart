import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import 'app_module.dart';

class ModulePlaceholderScreen extends StatelessWidget {
  const ModulePlaceholderScreen({required this.module, super.key});

  final AppModule module;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(module.title)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(module.icon, size: 56, color: AppColors.primary),
                  const SizedBox(height: 20),
                  Text(
                    '${module.title} belum tersedia',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Bagian ini akan dibuat pada ${module.stage}. '
                    'Data Bapak tetap tersimpan di perangkat.',
                    style: Theme.of(context).textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Kembali ke menu'),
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
