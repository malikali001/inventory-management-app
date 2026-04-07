import 'package:sqflite/sqflite.dart';

class Migrations {
  static Future<void> run(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _migrateV2(db);
    }
    if (oldVersion < 3) {
      await _migrateV3(db);
    }
    await db.execute(
      'UPDATE schema_version SET version = ? WHERE id = 1',
      [newVersion],
    );
  }

  /// V2: Add final_cost_per_unit to purchase_items and purchase_additional_costs table.
  static Future<void> _migrateV2(Database db) async {
    // Check if column already exists
    final cols = await db.rawQuery('PRAGMA table_info(purchase_items)');
    final hasCol = cols.any((c) => c['name'] == 'final_cost_per_unit');
    if (!hasCol) {
      await db.execute(
        'ALTER TABLE purchase_items ADD COLUMN final_cost_per_unit REAL DEFAULT NULL',
      );
    }

    // Create additional costs table if not exists
    await db.execute('''
      CREATE TABLE IF NOT EXISTS purchase_additional_costs (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        purchase_id INTEGER NOT NULL REFERENCES purchases(id) ON DELETE CASCADE,
        cost_name   TEXT    NOT NULL,
        amount      REAL    NOT NULL CHECK (amount >= 0)
      )
    ''');
  }

  /// V3: Add image_path to products.
  static Future<void> _migrateV3(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(products)');
    final hasCol = cols.any((c) => c['name'] == 'image_path');
    if (!hasCol) {
      await db.execute(
        "ALTER TABLE products ADD COLUMN image_path TEXT DEFAULT ''",
      );
    }
  }
}
