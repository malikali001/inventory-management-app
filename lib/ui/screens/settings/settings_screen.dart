import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:inventory_management/providers/theme_provider.dart';
import 'package:inventory_management/providers/database_provider.dart';
import 'package:inventory_management/providers/backup_provider.dart';
import 'package:inventory_management/providers/product_provider.dart';
import 'package:inventory_management/providers/inventory_provider.dart';
import 'package:inventory_management/providers/purchase_provider.dart';
import 'package:inventory_management/providers/sale_provider.dart';
import 'package:inventory_management/utils/formatters.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final themeNotifier = ref.read(themeModeProvider.notifier);
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final backupsAsync = ref.watch(autoBackupsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Appearance
          _SectionTitle('Appearance'),
          Card(
            child: SwitchListTile(
              title: const Text('Dark Mode'),
              subtitle: Text(isDark ? 'Dark theme active' : 'Light theme active'),
              secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
              value: isDark,
              onChanged: (_) => themeNotifier.toggleTheme(),
            ),
          ),
          const SizedBox(height: 20),

          // Create Backup
          _SectionTitle('Create Backup'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.backup),
              title: const Text('Create Backup'),
              subtitle: const Text('Export database as ZIP file'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                try {
                  final dir = await getTemporaryDirectory();
                  final timestamp = DateTime.now().toIso8601String()
                      .replaceAll(':', '-').split('.').first;
                  final destPath = p.join(dir.path, 'backup_$timestamp.zip');
                  await ref.read(backupRepositoryProvider).createBackup(destPath);
                  await Share.shareXFiles([XFile(destPath)], text: 'Inventory Manager Backup');
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Backup created'), backgroundColor: Colors.green),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Backup failed: $e'), backgroundColor: Colors.red),
                    );
                  }
                }
              },
            ),
          ),
          const SizedBox(height: 20),

          // Restore from Backup
          _SectionTitle('Restore from Backup'),
          Card(
            child: ListTile(
              leading: Icon(Icons.restore, color: cs.error),
              title: const Text('Restore from Backup'),
              subtitle: const Text('Replace current data with backup'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Restore Backup'),
                    content: const Text(
                      'This will replace all current data with the backup. '
                      'Current data will be lost. Continue?'
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text('Restore', style: TextStyle(color: cs.error)),
                      ),
                    ],
                  ),
                );
                if (confirm != true) return;

                final result = await FilePicker.platform.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: ['zip'],
                );
                if (result == null || result.files.single.path == null) return;

                try {
                  await ref.read(backupRepositoryProvider)
                      .restoreBackup(result.files.single.path!);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Backup restored successfully'),
                        backgroundColor: Colors.green),
                    );
                  }
                  // Invalidate all providers to reload data
                  ref.invalidate(productsProvider);
                  ref.invalidate(inventorySummaryProvider);
                  ref.invalidate(purchaseHistoryProvider);
                  ref.invalidate(saleHistoryProvider);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Restore failed: $e'), backgroundColor: Colors.red),
                    );
                  }
                }
              },
            ),
          ),
          const SizedBox(height: 20),

          // Auto-Backups
          _SectionTitle('Auto-Backups'),
          backupsAsync.when(
            data: (backups) {
              if (backups.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('No auto-backups yet',
                      style: TextStyle(color: cs.onSurfaceVariant)),
                  ),
                );
              }
              return Column(
                children: backups.map((b) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(Icons.archive_outlined),
                    title: Text(b['name'] as String, style: const TextStyle(fontSize: 13)),
                    subtitle: Text('${b['size_mb']} MB'),
                    trailing: IconButton(
                      icon: Icon(Icons.delete_outline, size: 20, color: cs.error),
                      onPressed: () async {
                        await ref.read(backupRepositoryProvider)
                            .deleteAutoBackup(b['path'] as String);
                        ref.invalidate(autoBackupsProvider);
                      },
                    ),
                  ),
                )).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const SizedBox(),
          ),
          const SizedBox(height: 20),

          // Google Drive
          _SectionTitle('Google Drive'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.cloud),
              title: const Text('Google Drive Sync'),
              subtitle: const Text('Coming soon — connect to sync backups'),
              trailing: const Icon(Icons.chevron_right),
              enabled: false,
            ),
          ),
          const SizedBox(height: 20),

          // About
          _SectionTitle('About'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Inventory Manager'),
              subtitle: const Text('Version 1.0.0'),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
