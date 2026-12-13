import 'package:material_ui/material_ui.dart';

import '../core/database/app_database.dart';
import '../features/home/home_screen.dart';
import 'app_theme.dart';

class CatatanApp extends StatelessWidget {
  const CatatanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Catatan Bapak',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const _DatabaseStartupScreen(),
    );
  }
}

class _DatabaseStartupScreen extends StatefulWidget {
  const _DatabaseStartupScreen();

  @override
  State<_DatabaseStartupScreen> createState() => _DatabaseStartupScreenState();
}

class _DatabaseStartupScreenState extends State<_DatabaseStartupScreen> {
  late Future<void> _databaseReady;

  @override
  void initState() {
    super.initState();
    _databaseReady = _openDatabase();
  }

  Future<void> _openDatabase() async {
    await AppDatabase.instance.database;
  }

  void _retry() {
    setState(() {
      _databaseReady = _openDatabase();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _databaseReady,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _DatabaseErrorScreen(onRetry: _retry);
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const _DatabaseLoadingScreen();
        }
        return const HomeScreen();
      },
    );
  }
}

class _DatabaseLoadingScreen extends StatelessWidget {
  const _DatabaseLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 20),
              Text('Menyiapkan catatan…', style: TextStyle(fontSize: 18)),
            ],
          ),
        ),
      ),
    );
  }
}

class _DatabaseErrorScreen extends StatelessWidget {
  const _DatabaseErrorScreen({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.storage_rounded, size: 48),
                const SizedBox(height: 16),
                Text(
                  'Catatan belum bisa dibuka',
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Penyimpanan lokal bermasalah. Data tidak diubah. Coba buka lagi.',
                  style: Theme.of(context).textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
