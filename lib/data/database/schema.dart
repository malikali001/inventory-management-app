import 'package:sqflite/sqflite.dart';
import 'package:inventory_management/utils/constants.dart';

class Schema {
  static Future<void> createTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS products (
        id                  INTEGER PRIMARY KEY AUTOINCREMENT,
        name                TEXT    NOT NULL,
        category            TEXT    DEFAULT '',
        base_unit           TEXT    NOT NULL DEFAULT 'piece',
        low_stock_threshold REAL    DEFAULT 0,
        is_active           INTEGER DEFAULT 1,
        image_path          TEXT    DEFAULT '',
        created_at          TEXT    DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS product_units (
        id                  INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id          INTEGER NOT NULL REFERENCES products(id) ON DELETE CASCADE,
        unit_name           TEXT    NOT NULL,
        conversion_to_base  REAL    NOT NULL DEFAULT 1 CHECK (conversion_to_base > 0),
        is_default_purchase INTEGER DEFAULT 0,
        is_default_sale     INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS inventory (
        product_id    INTEGER PRIMARY KEY REFERENCES products(id),
        quantity_base REAL    NOT NULL DEFAULT 0 CHECK (quantity_base >= 0),
        last_updated  TEXT    DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS purchases (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        date       TEXT NOT NULL,
        notes      TEXT DEFAULT '',
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS purchase_items (
        id                  INTEGER PRIMARY KEY AUTOINCREMENT,
        purchase_id         INTEGER NOT NULL REFERENCES purchases(id) ON DELETE CASCADE,
        product_id          INTEGER NOT NULL REFERENCES products(id),
        unit_id             INTEGER NOT NULL REFERENCES product_units(id),
        quantity            REAL    NOT NULL CHECK (quantity > 0),
        price_per_unit      REAL    NOT NULL CHECK (price_per_unit >= 0),
        quantity_base       REAL    NOT NULL CHECK (quantity_base > 0),
        final_cost_per_unit REAL    DEFAULT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS purchase_additional_costs (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        purchase_id INTEGER NOT NULL REFERENCES purchases(id) ON DELETE CASCADE,
        cost_name   TEXT    NOT NULL,
        amount      REAL    NOT NULL CHECK (amount >= 0)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sales (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        date       TEXT NOT NULL,
        notes      TEXT DEFAULT '',
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sale_items (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id        INTEGER NOT NULL REFERENCES sales(id) ON DELETE CASCADE,
        product_id     INTEGER NOT NULL REFERENCES products(id),
        unit_id        INTEGER NOT NULL REFERENCES product_units(id),
        quantity       REAL    NOT NULL CHECK (quantity > 0),
        price_per_unit REAL    NOT NULL CHECK (price_per_unit >= 0),
        quantity_base  REAL    NOT NULL CHECK (quantity_base > 0)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS saved_units (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        name          TEXT NOT NULL UNIQUE,
        default_count REAL NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS saved_categories (
        id   INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS schema_version (
        id      INTEGER PRIMARY KEY CHECK (id = 1),
        version INTEGER DEFAULT 0
      )
    ''');
  }

  static Future<void> seedDefaults(Database db) async {
    final batch = db.batch();
    for (final (name, count) in AppConstants.defaultUnits) {
      batch.rawInsert(
        'INSERT OR IGNORE INTO saved_units (name, default_count) VALUES (?, ?)',
        [name, count],
      );
    }
    for (final name in AppConstants.defaultCategories) {
      batch.rawInsert(
        'INSERT OR IGNORE INTO saved_categories (name) VALUES (?)',
        [name],
      );
    }
    await batch.commit(noResult: true);
  }
}
