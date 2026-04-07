import 'dart:io';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_management/data/database/database_helper.dart';
import 'package:inventory_management/data/repositories/backup_repository.dart';
import 'package:inventory_management/providers/theme_provider.dart';
import 'package:inventory_management/ui/navigation/app_router.dart';
import 'package:inventory_management/ui/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Global error handler
  FlutterError.onError = (details) {
    developer.log(
      'Flutter error: ${details.exception}',
      error: details.exception,
      stackTrace: details.stack,
      name: 'InventoryManager',
    );
  };

  // Detect fresh install before DB init creates the file
  final dbPath = await DatabaseHelper.instance.databasePath;
  final isFreshInstall = !File(dbPath).existsSync();

  await DatabaseHelper.instance.database;

  runApp(ProviderScope(
    child: InventoryApp(isFreshInstall: isFreshInstall),
  ));
}

class InventoryApp extends ConsumerStatefulWidget {
  final bool isFreshInstall;
  const InventoryApp({super.key, required this.isFreshInstall});

  @override
  ConsumerState<InventoryApp> createState() => _InventoryAppState();
}

class _InventoryAppState extends ConsumerState<InventoryApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Show backup restore offer on fresh install
    if (widget.isFreshInstall) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _offerBackupRestore();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Auto-backup when app goes to background
    if (state == AppLifecycleState.paused) {
      _safeAutoBackup();
    }
  }

  Future<void> _safeAutoBackup() async {
    try {
      await BackupRepository().autoBackup();
    } catch (e) {
      developer.log('Auto-backup failed: $e', name: 'InventoryManager');
    }
  }

  Future<void> _offerBackupRestore() async {
    final backupRepo = BackupRepository();
    final backups = await backupRepo.listAutoBackups();
    if (backups.isEmpty || !mounted) return;

    final latest = backups.first;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backup Found'),
        content: Text(
          'A previous backup was found:\n\n'
          '  ${latest['name']}\n'
          '  Size: ${latest['size_mb']} MB\n\n'
          'Would you like to restore it?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Start Fresh'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        await backupRepo.restoreBackup(latest['path'] as String);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Backup restored successfully'),
              backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Restore failed: $e'),
              backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Inventory Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
