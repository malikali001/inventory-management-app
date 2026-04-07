import 'package:sqflite/sqflite.dart';
import 'package:inventory_management/data/database/database_helper.dart';

class PickerRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<List<Map<String, dynamic>>> getAllUnits() async {
    final db = await _db;
    return await db.query('saved_units', orderBy: 'name');
  }

  Future<void> addCustomUnit(String name, double defaultCount) async {
    final db = await _db;
    await db.rawInsert(
      'INSERT OR IGNORE INTO saved_units (name, default_count) VALUES (?, ?)',
      [name, defaultCount],
    );
  }

  Future<void> updateUnitCount(String name, double defaultCount) async {
    final db = await _db;
    await db.update('saved_units', {'default_count': defaultCount},
      where: 'name = ?', whereArgs: [name]);
  }

  Future<List<String>> getAllCategories() async {
    final db = await _db;
    final rows = await db.query('saved_categories', orderBy: 'name');
    return rows.map((r) => r['name'] as String).toList();
  }

  Future<void> addCustomCategory(String name) async {
    final db = await _db;
    await db.rawInsert(
      'INSERT OR IGNORE INTO saved_categories (name) VALUES (?)',
      [name],
    );
  }
}
