import 'dart:io';
import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:inventory_management/data/database/database_helper.dart';
import 'package:inventory_management/utils/constants.dart';

class BackupRepository {
  Future<String> get _backupsDir async {
    final dir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(dir.path, 'InventoryManager', 'backups'));
    if (!backupDir.existsSync()) {
      backupDir.createSync(recursive: true);
    }
    return backupDir.path;
  }

  Future<String> createBackup(String destPath) async {
    final dbHelper = DatabaseHelper.instance;
    final dbPath = await dbHelper.databasePath;

    // Checkpoint WAL
    final db = await dbHelper.database;
    await db.rawQuery('PRAGMA wal_checkpoint(FULL)');

    // Read database file
    final dbFile = File(dbPath);
    final dbBytes = await dbFile.readAsBytes();

    // Create zip
    final archive = Archive();
    archive.addFile(ArchiveFile('inventory.db', dbBytes.length, dbBytes));
    final zipData = ZipEncoder().encode(archive);

    if (zipData != null) {
      final zipFile = File(destPath);
      await zipFile.writeAsBytes(zipData);
      return destPath;
    }
    throw Exception('Failed to create backup archive');
  }

  Future<void> restoreBackup(String zipPath) async {
    final zipFile = File(zipPath);
    final bytes = await zipFile.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    // Validate
    final dbEntry = archive.files.where((f) => f.name == 'inventory.db');
    if (dbEntry.isEmpty) {
      throw Exception('Invalid backup: inventory.db not found in archive');
    }

    // Extract to temp
    final tempDir = await getTemporaryDirectory();
    final tempDb = File(p.join(tempDir.path, 'restore_inventory.db'));
    await tempDb.writeAsBytes(dbEntry.first.content as List<int>);

    // Replace database
    await DatabaseHelper.instance.replaceDatabase(tempDb.path);

    // Cleanup
    if (tempDb.existsSync()) await tempDb.delete();
  }

  Future<String> autoBackup() async {
    final dir = await _backupsDir;
    final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
    final destPath = p.join(dir, 'auto_backup_$timestamp.zip');

    await createBackup(destPath);
    await _pruneAutoBackups();
    return destPath;
  }

  Future<void> _pruneAutoBackups() async {
    final dir = await _backupsDir;
    final backupDir = Directory(dir);
    final files = backupDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.zip'))
        .toList()
      ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));

    if (files.length > AppConstants.maxAutoBackups) {
      for (var i = AppConstants.maxAutoBackups; i < files.length; i++) {
        await files[i].delete();
      }
    }
  }

  Future<List<Map<String, dynamic>>> listAutoBackups() async {
    final dir = await _backupsDir;
    final backupDir = Directory(dir);
    if (!backupDir.existsSync()) return [];

    final files = backupDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.zip'))
        .toList()
      ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));

    return files.map((f) {
      final stat = f.statSync();
      return {
        'name': p.basename(f.path),
        'path': f.path,
        'size_mb': (stat.size / (1024 * 1024)).toStringAsFixed(2),
        'date': stat.modified.toIso8601String(),
      };
    }).toList();
  }

  Future<void> deleteAutoBackup(String path) async {
    final file = File(path);
    if (file.existsSync()) await file.delete();
  }

  Future<String> getBackupsFolder() async => await _backupsDir;
}
