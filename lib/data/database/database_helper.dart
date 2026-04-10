import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:inventory_management/data/database/schema.dart';
import 'package:inventory_management/data/database/migrations.dart';
import 'package:inventory_management/utils/constants.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<String> get databasePath async {
    final dir = await getApplicationDocumentsDirectory();
    final appDir = Directory(join(dir.path, 'InventoryManager'));
    if (!appDir.existsSync()) {
      appDir.createSync(recursive: true);
    }
    return join(appDir.path, AppConstants.databaseName);
  }

  Future<Database> _initDatabase() async {
    final path = await databasePath;
    return await openDatabase(
      path,
      version: AppConstants.databaseVersion,
      onCreate: (db, version) async {
        await Schema.createTables(db);
        await Schema.seedDefaults(db);
        await db.execute(
          'INSERT OR IGNORE INTO schema_version (id, version) VALUES (1, $version)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        await Migrations.run(db, oldVersion, newVersion);
      },
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        await db.rawQuery('PRAGMA journal_mode = WAL');
      },
    );
  }

  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  /// Replace the current database with a restored one (for backup restore).
  Future<void> replaceDatabase(String newDbPath) async {
    await closeDatabase();
    final path = await databasePath;
    final newFile = File(newDbPath);
    await newFile.copy(path);
    _database = await _initDatabase();
  }
}
