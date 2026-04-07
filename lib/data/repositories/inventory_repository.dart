import 'package:sqflite/sqflite.dart';
import 'package:inventory_management/data/database/database_helper.dart';

class InventoryRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<void> adjustStock(int productId, double deltaBase) async {
    final db = await _db;
    if (deltaBase >= 0) {
      // Upsert: insert or update
      await db.rawInsert('''
        INSERT INTO inventory (product_id, quantity_base, last_updated)
        VALUES (?, ?, CURRENT_TIMESTAMP)
        ON CONFLICT(product_id) DO UPDATE SET
          quantity_base = quantity_base + ?,
          last_updated = CURRENT_TIMESTAMP
      ''', [productId, deltaBase, deltaBase]);
    } else {
      await db.rawUpdate('''
        UPDATE inventory SET
          quantity_base = quantity_base + ?,
          last_updated = CURRENT_TIMESTAMP
        WHERE product_id = ?
      ''', [deltaBase, productId]);
    }
  }

  Future<double> getStock(int productId) async {
    final db = await _db;
    final rows = await db.query('inventory',
      columns: ['quantity_base'],
      where: 'product_id = ?',
      whereArgs: [productId],
    );
    if (rows.isEmpty) return 0;
    return (rows.first['quantity_base'] as num).toDouble();
  }

  Future<List<Map<String, dynamic>>> getInventorySummary() async {
    final db = await _db;
    return await db.rawQuery('''
      SELECT
        p.id, p.name, p.category, p.base_unit, p.low_stock_threshold,
        p.image_path,
        COALESCE(i.quantity_base, 0) as quantity_base,
        (SELECT pu.unit_name FROM product_units pu
         WHERE pu.product_id = p.id AND pu.is_default_sale = 1 LIMIT 1) as default_unit,
        (SELECT pu.conversion_to_base FROM product_units pu
         WHERE pu.product_id = p.id AND pu.is_default_sale = 1 LIMIT 1) as default_conversion,
        (SELECT pi2.final_cost_per_unit FROM purchase_items pi2
         JOIN purchases pu2 ON pu2.id = pi2.purchase_id
         WHERE pi2.product_id = p.id AND pi2.final_cost_per_unit IS NOT NULL
         ORDER BY pu2.date DESC, pu2.id DESC LIMIT 1) as final_cost,
        (SELECT pi2.price_per_unit FROM purchase_items pi2
         JOIN purchases pu2 ON pu2.id = pi2.purchase_id
         WHERE pi2.product_id = p.id
         ORDER BY pu2.date DESC, pu2.id DESC LIMIT 1) as last_price,
        (SELECT pi2.unit_id FROM purchase_items pi2
         JOIN purchases pu2 ON pu2.id = pi2.purchase_id
         WHERE pi2.product_id = p.id
         ORDER BY pu2.date DESC, pu2.id DESC LIMIT 1) as last_unit_id
      FROM products p
      LEFT JOIN inventory i ON i.product_id = p.id
      WHERE p.is_active = 1
      ORDER BY p.name
    ''');
  }

  Future<Map<String, dynamic>> getTotalInventoryValue() async {
    final summary = await getInventorySummary();
    double totalValue = 0;
    for (final row in summary) {
      final qty = (row['quantity_base'] as num?)?.toDouble() ?? 0;
      if (qty <= 0) continue;

      double costPerBase = 0;
      final finalCost = (row['final_cost'] as num?)?.toDouble();
      final lastPrice = (row['last_price'] as num?)?.toDouble();

      if (finalCost != null) {
        // final_cost_per_unit is in the purchase unit, need conversion
        final lastUnitId = row['last_unit_id'] as int?;
        if (lastUnitId != null) {
          final db = await _db;
          final unitRows = await db.query('product_units',
            where: 'id = ?', whereArgs: [lastUnitId]);
          if (unitRows.isNotEmpty) {
            final conv = (unitRows.first['conversion_to_base'] as num).toDouble();
            costPerBase = finalCost / conv;
          }
        }
      } else if (lastPrice != null) {
        final lastUnitId = row['last_unit_id'] as int?;
        if (lastUnitId != null) {
          final db = await _db;
          final unitRows = await db.query('product_units',
            where: 'id = ?', whereArgs: [lastUnitId]);
          if (unitRows.isNotEmpty) {
            final conv = (unitRows.first['conversion_to_base'] as num).toDouble();
            costPerBase = lastPrice / conv;
          }
        }
      }
      totalValue += qty * costPerBase;
    }
    return {'total_value': totalValue};
  }
}
